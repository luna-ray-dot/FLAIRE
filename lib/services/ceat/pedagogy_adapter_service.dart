import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/emotional_state.dart';
import '../../models/ceat/cognitive_metrics.dart';
import '../../models/ceat/pedagogy_style.dart';
import '../../models/student_profile.dart';
import '../premium_ai_service.dart';
import 'emotion_detection_service.dart';
import 'cognitive_monitor_service.dart';

/// Service for adaptive pedagogy - dynamically adjusts teaching style
class PedagogyAdapterService {
  // Use singleton instance to prevent circular dependency
  final PremiumAIService _aiService = PremiumAIService();
  final EmotionDetectionService _emotionService = EmotionDetectionService();
  final CognitiveMonitorService _cognitiveService = CognitiveMonitorService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate adaptive explanation based on student state
  Future<AdaptiveExplanation> generateExplanation({
    required String concept,
    required String userId,
    required String sessionId,
    String? studentQuestion,
    String? previousExplanation,
  }) async {
    try {
      // Step 1: Assess current emotional state
      final emotionalState = studentQuestion != null
          ? await _emotionService.analyzeTextEmotion(studentQuestion)
          : await _getLastKnownEmotion(userId);

      // Step 2: Monitor cognitive load
      final cognitiveMetrics = await _cognitiveService.monitorCognitiveLoad(
        userId: userId,
        sessionId: sessionId,
      );

      // Step 3: Retrieve student profile
      final profile = await _getStudentProfile(userId);

      // Step 4: Determine optimal pedagogy style
      final pedagogyStyle = _determinePedagogyStyle(
        emotion: emotionalState,
        cognitive: cognitiveMetrics,
        profile: profile,
      );

      // Step 5: Generate tailored content
      final content = await _generateTailoredContent(
        concept: concept,
        style: pedagogyStyle,
        studentQuestion: studentQuestion,
        previousExplanation: previousExplanation,
      );

      final explanation = AdaptiveExplanation(
        concept: concept,
        content: content,
        style: pedagogyStyle,
        timestamp: DateTime.now(),
        emotionalTrigger: emotionalState.emotion.name,
      );

      // Step 6: Log adaptation for analytics
      await _logAdaptation(userId, sessionId, explanation, emotionalState);

      return explanation;
    } catch (e) {
      print('Error generating adaptive explanation: $e');
      // Fallback to standard explanation
      return _fallbackExplanation(concept, studentQuestion);
    }
  }

  /// Determine optimal pedagogy style based on learner state
  PedagogyStyle _determinePedagogyStyle({
    required EmotionalState emotion,
    required CognitiveMetrics cognitive,
    required StudentProfile profile,
  }) {
    // Decision matrix: emotion + cognitive load + learning style

    // HIGH PRIORITY: Handle negative emotions first
    if (emotion.emotion == EmotionType.frustrated) {
      return PedagogyStyle.forFrustrated().copyWith(
        customInstruction: _getStyleInstruction(profile),
      );
    }

    if (emotion.emotion == EmotionType.confused) {
      return PedagogyStyle.forConfused().copyWith(
        customInstruction: _getStyleInstruction(profile),
      );
    }

    if (emotion.emotion == EmotionType.overwhelmed) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.fundamental,
        tone: Tone.gentle,
        approach: Approach.stepByStep,
        exampleCount: 3,
        visualAids: true,
        breakDownSteps: true,
        encouragementFrequency: EncouragementFrequency.high,
        suggestBreak: true,
        checkUnderstanding: true,
        customInstruction:
            'Be extremely patient and break down into tiny steps',
      );
    }

    // MEDIUM PRIORITY: Handle cognitive load
    if (emotion.emotion == EmotionType.tired ||
        cognitive.load == CognitiveLoad.high) {
      return PedagogyStyle.forTired().copyWith(
        customInstruction:
            'Keep explanations brief and simple. Student is tired.',
      );
    }

    // LOW PRIORITY: Handle boredom/low challenge
    if (emotion.emotion == EmotionType.bored ||
        cognitive.load == CognitiveLoad.low) {
      return PedagogyStyle.forBored().copyWith(
        customInstruction: 'Challenge the student. Push them to think deeper.',
      );
    }

    // POSITIVE STATES: Optimize for learning style
    if (emotion.emotion == EmotionType.confident) {
      return PedagogyStyle.forConfident().copyWith(
        customInstruction: _getStyleInstruction(profile),
      );
    }

    if (emotion.emotion == EmotionType.excited) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.enthusiastic,
        approach: Approach.problemBased,
        exampleCount: 2,
        visualAids: true,
        breakDownSteps: false,
        encouragementFrequency: EncouragementFrequency.medium,
        provideChallenge: true,
      );
    }

    // DEFAULT: Engaged student - adapt to learning style preference
    return _adaptToLearningStyle(profile, cognitive.load);
  }

  /// Adapt pedagogy to student's learning style preference
  PedagogyStyle _adaptToLearningStyle(
      StudentProfile profile, CognitiveLoad load) {
    final learningStyle = profile.learningStyle.toLowerCase();

    // Visual learner
    if (learningStyle.contains('visual')) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.friendly,
        approach: Approach.visualBased,
        exampleCount: 3,
        visualAids: true,
        breakDownSteps: true,
        encouragementFrequency: EncouragementFrequency.medium,
        customInstruction: 'Use diagrams, charts, and visual descriptions',
      );
    }

    // Kinesthetic learner (hands-on)
    if (learningStyle.contains('kinesthetic') ||
        learningStyle.contains('hands-on')) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.friendly,
        approach: Approach.problemBased,
        exampleCount: 2,
        visualAids: false,
        breakDownSteps: false,
        encouragementFrequency: EncouragementFrequency.medium,
        customInstruction: 'Provide practical examples and exercises to try',
      );
    }

    // Auditory learner (reading/listening)
    if (learningStyle.contains('auditory') ||
        learningStyle.contains('reading')) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.friendly,
        approach: Approach.storyBased,
        exampleCount: 2,
        visualAids: false,
        breakDownSteps: false,
        encouragementFrequency: EncouragementFrequency.medium,
        customInstruction: 'Use narrative explanations with rich detail',
      );
    }

    // Logical learner
    if (learningStyle.contains('logical') ||
        learningStyle.contains('analytical')) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.collaborative,
        approach: Approach.stepByStep,
        exampleCount: 2,
        visualAids: true,
        breakDownSteps: true,
        encouragementFrequency: EncouragementFrequency.low,
        customInstruction: 'Use logical reasoning and structured arguments',
      );
    }

    // Default: Balanced approach
    return PedagogyStyle.balanced();
  }

  /// Get learning style specific instruction
  String _getStyleInstruction(StudentProfile profile) {
    final style = profile.learningStyle.toLowerCase();

    if (style.contains('visual')) {
      return 'Student prefers visual learning. Use diagrams and imagery.';
    } else if (style.contains('kinesthetic')) {
      return 'Student learns by doing. Provide practical examples.';
    } else if (style.contains('auditory')) {
      return 'Student prefers detailed verbal explanations.';
    } else if (style.contains('logical')) {
      return 'Student thinks analytically. Use structured logic.';
    }

    return 'Adapt to student needs as they emerge.';
  }

  /// Generate tailored content using GPT-4
  Future<String> _generateTailoredContent({
    required String concept,
    required PedagogyStyle style,
    String? studentQuestion,
    String? previousExplanation,
  }) async {
    final prompt = _buildAdaptivePrompt(
      concept: concept,
      style: style,
      question: studentQuestion,
      previousExplanation: previousExplanation,
    );

    return await _aiService.chatWithGPT(prompt);
  }

  /// Build adaptive prompt for GPT-4
  String _buildAdaptivePrompt({
    required String concept,
    required PedagogyStyle style,
    String? question,
    String? previousExplanation,
  }) {
    final buffer = StringBuffer();

    // System role
    buffer.writeln(
        'You are an expert adaptive AI tutor with deep pedagogical knowledge.');
    buffer.writeln('\nTopic: $concept');

    if (question != null) {
      buffer.writeln('Student asked: "$question"');
    }

    if (previousExplanation != null) {
      buffer.writeln('\nPrevious explanation (student didn\'t understand):');
      buffer.writeln(previousExplanation);
      buffer.writeln('\nREWRITE using a different approach.');
    }

    // Complexity level
    buffer.writeln(
        '\n📊 COMPLEXITY LEVEL: ${style.complexity.name.toUpperCase()}');
    switch (style.complexity) {
      case ComplexityLevel.fundamental:
        buffer.writeln(
            '→ Explain like to a complete beginner. No prior knowledge assumed.');
        buffer.writeln('→ Use very simple language. Define every term.');
        break;
      case ComplexityLevel.simple:
        buffer.writeln('→ Keep it simple and clear. Minimal jargon.');
        buffer.writeln('→ Assume basic general knowledge only.');
        break;
      case ComplexityLevel.intermediate:
        buffer.writeln('→ Assume foundational understanding of the subject.');
        buffer.writeln('→ Use standard terminology with brief explanations.');
        break;
      case ComplexityLevel.advanced:
        buffer.writeln('→ Provide deep insights and nuanced understanding.');
        buffer
            .writeln('→ Student can handle complexity and advanced concepts.');
        break;
    }

    // Tone
    buffer.writeln('\n🎭 TONE: ${style.tone.name.toUpperCase()}');
    switch (style.tone) {
      case Tone.encouraging:
        buffer.writeln('→ Be warm, supportive, and reassuring.');
        buffer.writeln('→ Build confidence with positive reinforcement.');
        break;
      case Tone.patient:
        buffer.writeln('→ Be calm, understanding, and never rush.');
        buffer.writeln('→ Show empathy for the learning struggle.');
        break;
      case Tone.challenging:
        buffer.writeln('→ Push the student to think deeper.');
        buffer.writeln('→ Ask probing questions that extend understanding.');
        break;
      case Tone.friendly:
        buffer.writeln('→ Be conversational and approachable.');
        buffer.writeln('→ Like explaining to a friend over coffee.');
        break;
      case Tone.collaborative:
        buffer.writeln('→ Think alongside the student as a peer.');
        buffer.writeln('→ "Let\'s figure this out together" mindset.');
        break;
      case Tone.gentle:
        buffer.writeln('→ Be soft, caring, and nurturing.');
        buffer.writeln('→ Student needs emotional support right now.');
        break;
      case Tone.enthusiastic:
        buffer.writeln('→ Be energetic and exciting!');
        buffer.writeln('→ Show passion for the topic.');
        break;
    }

    // Approach
    buffer.writeln(
        '\n🎯 TEACHING APPROACH: ${style.approach.name.toUpperCase()}');
    switch (style.approach) {
      case Approach.analogyBased:
        buffer.writeln('→ Use creative analogies and metaphors.');
        buffer.writeln('→ Connect to familiar everyday concepts.');
        break;
      case Approach.storyBased:
        buffer.writeln('→ Explain through a narrative or story.');
        buffer.writeln('→ Make it engaging and memorable.');
        break;
      case Approach.stepByStep:
        buffer.writeln('→ Break into clear numbered steps.');
        buffer.writeln('→ Linear progression with explicit logic.');
        break;
      case Approach.problemBased:
        buffer.writeln('→ Present a problem to solve together.');
        buffer.writeln('→ Learn through active problem-solving.');
        break;
      case Approach.socratic:
        buffer.writeln('→ Ask guiding questions to lead student to answer.');
        buffer.writeln('→ Help them discover the concept themselves.');
        break;
      case Approach.balanced:
        buffer.writeln('→ Mix explanations, examples, and questions.');
        buffer.writeln('→ Versatile teaching approach.');
        break;
      case Approach.visualBased:
        buffer.writeln('→ Use ASCII diagrams, charts, visual descriptions.');
        buffer.writeln('→ Paint a picture with words.');
        break;
      case Approach.exampleHeavy:
        buffer.writeln('→ Lead with multiple concrete examples.');
        buffer.writeln('→ Induce understanding from examples.');
        break;
    }

    // Examples
    if (style.exampleCount > 0) {
      buffer.writeln(
          '\n📚 EXAMPLES: Provide exactly ${style.exampleCount} concrete examples.');
    }

    // Visual aids
    if (style.visualAids) {
      buffer.writeln(
          '\n🎨 VISUAL AIDS: Use text-based diagrams, ASCII art, or visual descriptions.');
    }

    // Step breakdown
    if (style.breakDownSteps) {
      buffer.writeln(
          '\n📝 BREAKDOWN: Break the concept into small, digestible chunks.');
      buffer.writeln('   Use numbered lists or bullet points for clarity.');
    }

    // Encouragement
    switch (style.encouragementFrequency) {
      case EncouragementFrequency.high:
        buffer.writeln(
            '\n💪 ENCOURAGEMENT: Include frequent positive reinforcement.');
        buffer.writeln('   "You\'ve got this!", "Great question!", etc.');
        break;
      case EncouragementFrequency.medium:
        buffer.writeln(
            '\n💪 ENCOURAGEMENT: Include moderate encouragement when appropriate.');
        break;
      case EncouragementFrequency.low:
        buffer.writeln(
            '\n💪 ENCOURAGEMENT: Minimal cheerleading. Focus on content.');
        break;
    }

    // Special instructions
    if (style.suggestBreak) {
      buffer.writeln(
          '\n⏸️  END NOTE: Gently suggest taking a short break after this.');
    }

    if (style.provideChallenge) {
      buffer.writeln(
          '\n🚀 END CHALLENGE: Conclude with a thought-provoking question to extend learning.');
    }

    if (style.checkUnderstanding) {
      buffer.writeln(
          '\n✅ END CHECK: Finish by asking a simple question to verify understanding.');
    }

    if (style.customInstruction != null) {
      buffer.writeln('\n🎯 SPECIAL: ${style.customInstruction}');
    }

    buffer.writeln('\n---');
    buffer.writeln('Now, provide your adaptive explanation:');

    return buffer.toString();
  }

  /// Get last known emotional state
  Future<EmotionalState> _getLastKnownEmotion(String userId) async {
    return await _emotionService.getLastKnownEmotion(userId);
  }

  /// Get student profile
  Future<StudentProfile> _getStudentProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) {
        // Return default profile
        return StudentProfile(
          id: userId,
          userId: userId,
          learningStyle: 'visual',
          learningSpeed: 'medium',
          studyGoal: 'improve_grades',
          availableHours: {},
          preferredStudyTime: 'evening',
          sessionDuration: 25,
          breakDuration: 5,
          weakestSubjects: [],
          strengths: [],
          motivationType: 'achievement',
          difficultyPreference: 'moderate',
          studyHabits: {},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }

      return StudentProfile.fromFirestore(doc);
    } catch (e) {
      print('Error getting student profile: $e');
      // Return default profile
      return StudentProfile(
        id: userId,
        userId: userId,
        learningStyle: 'visual',
        learningSpeed: 'medium',
        studyGoal: 'improve_grades',
        availableHours: {},
        preferredStudyTime: 'evening',
        sessionDuration: 25,
        breakDuration: 5,
        weakestSubjects: [],
        strengths: [],
        motivationType: 'achievement',
        difficultyPreference: 'moderate',
        studyHabits: {},
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  /// Log pedagogy adaptation
  Future<void> _logAdaptation(
    String userId,
    String sessionId,
    AdaptiveExplanation explanation,
    EmotionalState emotion,
  ) async {
    try {
      await _firestore
          .collection('pedagogy_adaptations')
          .doc(
              '${userId}_${sessionId}_${DateTime.now().millisecondsSinceEpoch}')
          .set({
        'userId': userId,
        'sessionId': sessionId,
        ...explanation.toMap(),
        'emotionalState': emotion.toMap(),
      });
    } catch (e) {
      print('Error logging adaptation: $e');
    }
  }

  /// Fallback explanation (no adaptation)
  AdaptiveExplanation _fallbackExplanation(String concept, String? question) {
    return AdaptiveExplanation(
      concept: concept,
      content: question != null
          ? 'Let me explain $concept in response to your question: "$question"...'
          : 'Let me explain $concept...',
      style: PedagogyStyle.balanced(),
      timestamp: DateTime.now(),
    );
  }
}

/// Extension to add copyWith to PedagogyStyle
extension PedagogyStyleExtension on PedagogyStyle {
  PedagogyStyle copyWith({
    ComplexityLevel? complexity,
    Tone? tone,
    Approach? approach,
    int? exampleCount,
    bool? visualAids,
    bool? breakDownSteps,
    EncouragementFrequency? encouragementFrequency,
    bool? suggestBreak,
    bool? provideChallenge,
    bool? checkUnderstanding,
    String? customInstruction,
  }) {
    return PedagogyStyle(
      complexity: complexity ?? this.complexity,
      tone: tone ?? this.tone,
      approach: approach ?? this.approach,
      exampleCount: exampleCount ?? this.exampleCount,
      visualAids: visualAids ?? this.visualAids,
      breakDownSteps: breakDownSteps ?? this.breakDownSteps,
      encouragementFrequency:
          encouragementFrequency ?? this.encouragementFrequency,
      suggestBreak: suggestBreak ?? this.suggestBreak,
      provideChallenge: provideChallenge ?? this.provideChallenge,
      checkUnderstanding: checkUnderstanding ?? this.checkUnderstanding,
      customInstruction: customInstruction ?? this.customInstruction,
    );
  }
}
