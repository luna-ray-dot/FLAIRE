import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/ceat/emotional_state.dart';
import '../../models/ceat/cognitive_metrics.dart';
import '../../models/ceat/pedagogy_style.dart';
import '../../models/ceat/motivation_profile.dart';
import 'emotion_detection_service.dart';
import 'cognitive_monitor_service.dart';
import 'pedagogy_adapter_service.dart';
import 'memory_graph_service.dart';
import 'motivation_profile_service.dart';

/// Unified response from CEAT Engine containing all adaptive elements
class AdaptiveResponse {
  final String content;
  final String encouragement;
  final List<String> recommendations;
  final EmotionalState emotionalState;
  final CognitiveMetrics cognitiveMetrics;
  final PedagogyStyle pedagogyStyle;
  final MotivationProfile? motivationProfile;
  final List<String> conceptsDueForReview;
  final Map<String, dynamic> metadata;

  AdaptiveResponse({
    required this.content,
    required this.encouragement,
    required this.recommendations,
    required this.emotionalState,
    required this.cognitiveMetrics,
    required this.pedagogyStyle,
    this.motivationProfile,
    required this.conceptsDueForReview,
    required this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'content': content,
        'encouragement': encouragement,
        'recommendations': recommendations,
        'emotional_state': emotionalState.toMap(),
        'cognitive_metrics': cognitiveMetrics.toMap(),
        'pedagogy_style': pedagogyStyle.toMap(),
        'motivation_profile': motivationProfile?.toMap(),
        'concepts_due_for_review': conceptsDueForReview,
        'metadata': metadata,
        'timestamp': FieldValue.serverTimestamp(),
      };
}

/// Cognitive-Emotional Adaptive Tutor (CEAT) Engine
///
/// Orchestrates all CEAT components into a unified adaptive learning pipeline:
/// 1. Multi-modal emotion detection (text + voice + performance)
/// 2. Real-time cognitive load monitoring (fatigue detection)
/// 3. Dynamic pedagogy adaptation (teaching style optimization)
/// 4. Spaced repetition scheduling (SM-2 + forgetting curves)
/// 5. Behavioral motivation profiling (personality-based encouragement)
///
/// The engine coordinates these systems to provide personalized, real-time
/// adaptive learning experiences that respond to the learner's emotional,
/// cognitive, and motivational state.
class CEATEngineService {
  // Singleton pattern to prevent circular dependency
  static final CEATEngineService _instance = CEATEngineService._internal();
  factory CEATEngineService() => _instance;

  final EmotionDetectionService _emotionService = EmotionDetectionService();
  final CognitiveMonitorService _cognitiveService = CognitiveMonitorService();
  final PedagogyAdapterService _pedagogyService = PedagogyAdapterService();
  final MemoryGraphService _memoryService = MemoryGraphService();
  final MotivationProfileService _motivationService =
      MotivationProfileService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // State caching for performance optimization
  final Map<String, EmotionalState> _emotionCache = {};
  final Map<String, CognitiveMetrics> _cognitiveCache = {};
  final Map<String, MotivationProfile> _motivationCache = {};
  static const Duration _cacheExpiration = Duration(minutes: 5);

  CEATEngineService._internal();

  /// Main adaptation pipeline
  ///
  /// Coordinates all CEAT components to generate a personalized adaptive response
  /// based on the learner's current state across multiple dimensions.
  ///
  /// [userId] - Unique learner identifier
  /// [sessionId] - Current study session ID
  /// [userMessage] - Optional text input from learner
  /// [audioPath] - Optional path to voice recording
  /// [concepts] - Concepts being studied in this interaction
  /// [performance] - Current performance score (0.0 - 1.0)
  /// [learningStyle] - Learner's preferred learning style
  Future<AdaptiveResponse> adapt({
    required String userId,
    required String sessionId,
    String? userMessage,
    String? audioPath,
    List<String>? concepts,
    double performance = 0.5,
    String learningStyle = 'visual',
  }) async {
    try {
      final startTime = DateTime.now();

      // Step 1: Detect emotional state (multi-modal)
      debugPrint('CEAT Engine: Detecting emotion...');
      final emotionalState = await _detectEmotion(
        userId: userId,
        sessionId: sessionId,
        userMessage: userMessage,
        audioPath: audioPath,
        performance: performance,
      );

      // Step 2: Monitor cognitive load
      debugPrint('CEAT Engine: Monitoring cognitive load...');
      final cognitiveMetrics = await _assessCognitiveLoad(
        userId: userId,
        sessionId: sessionId,
      );

      // Step 3: Get/update motivation profile
      debugPrint('CEAT Engine: Analyzing motivation...');
      final motivationProfile = await _getMotivationProfile(userId);

      // Step 4: Determine optimal pedagogy style
      debugPrint('CEAT Engine: Adapting pedagogy...');
      final pedagogyStyle = await _determinePedagogyStyle(
        emotionalState: emotionalState,
        cognitiveMetrics: cognitiveMetrics,
        learningStyle: learningStyle,
      );

      // Step 5: Generate adaptive content
      debugPrint('CEAT Engine: Generating adaptive content...');
      final content = await _generateAdaptiveContent(
        sessionId: sessionId,
        pedagogyStyle: pedagogyStyle,
        emotionalState: emotionalState,
        cognitiveMetrics: cognitiveMetrics,
        concepts: concepts ?? [],
      );

      // Step 6: Update memory graph with performance
      debugPrint('CEAT Engine: Updating memory graph...');
      final conceptsDue = await _updateMemoryGraph(
        userId: userId,
        concepts: concepts ?? [],
        performance: performance,
      );

      // Step 7: Generate encouragement
      debugPrint('CEAT Engine: Generating encouragement...');
      final encouragement = await _generateEncouragement(
        userId: userId,
        emotionalState: emotionalState,
        motivationProfile: motivationProfile,
        performance: performance,
      );

      // Step 8: Generate recommendations
      final recommendations = _generateRecommendations(
        emotionalState: emotionalState,
        cognitiveMetrics: cognitiveMetrics,
        conceptsDue: conceptsDue,
      );

      // Log adaptation to Firestore
      final duration = DateTime.now().difference(startTime);
      await _logAdaptation(
        userId: userId,
        sessionId: sessionId,
        emotionalState: emotionalState,
        cognitiveMetrics: cognitiveMetrics,
        pedagogyStyle: pedagogyStyle,
        processingTime: duration.inMilliseconds,
      );

      debugPrint(
          'CEAT Engine: Adaptation complete in ${duration.inMilliseconds}ms');

      return AdaptiveResponse(
        content: content,
        encouragement: encouragement,
        recommendations: recommendations,
        emotionalState: emotionalState,
        cognitiveMetrics: cognitiveMetrics,
        pedagogyStyle: pedagogyStyle,
        motivationProfile: motivationProfile,
        conceptsDueForReview: conceptsDue,
        metadata: {
          'processing_time_ms': duration.inMilliseconds,
          'performance': performance,
          'learning_style': learningStyle,
          'concepts_studied': concepts?.length ?? 0,
        },
      );
    } catch (e, stack) {
      debugPrint('CEAT Engine Error: $e\n$stack');
      // Graceful fallback with default response
      return _createFallbackResponse(userId, sessionId, e.toString());
    }
  }

  /// Detect emotional state using multi-modal fusion
  Future<EmotionalState> _detectEmotion({
    required String userId,
    required String sessionId,
    String? userMessage,
    String? audioPath,
    double performance = 0.5,
  }) async {
    // Check cache first
    final cacheKey = '$userId-$sessionId-emotion';
    if (_emotionCache.containsKey(cacheKey)) {
      final cached = _emotionCache[cacheKey]!;
      if (DateTime.now().difference(cached.timestamp) < _cacheExpiration) {
        return cached;
      }
    }

    // Multi-modal detection
    final state = await _emotionService.detectEmotion(
      userId: userId,
      sessionId: sessionId,
      text: userMessage,
      audioPath: audioPath,
    );

    // Cache result
    _emotionCache[cacheKey] = state;

    return state;
  }

  /// Assess cognitive load and fatigue
  Future<CognitiveMetrics> _assessCognitiveLoad({
    required String userId,
    required String sessionId,
  }) async {
    // Check cache
    final cacheKey = '$userId-$sessionId-cognitive';
    if (_cognitiveCache.containsKey(cacheKey)) {
      final cached = _cognitiveCache[cacheKey]!;
      if (DateTime.now().difference(cached.timestamp) < _cacheExpiration) {
        return cached;
      }
    }

    // Monitor cognitive state
    final metrics = await _cognitiveService.monitorCognitiveLoad(
      userId: userId,
      sessionId: sessionId,
    );

    // Cache result
    _cognitiveCache[cacheKey] = metrics;

    return metrics;
  }

  /// Get or create motivation profile
  Future<MotivationProfile?> _getMotivationProfile(String userId) async {
    // Check cache
    if (_motivationCache.containsKey(userId)) {
      final cached = _motivationCache[userId]!;
      if (DateTime.now().difference(cached.lastUpdated) < Duration(hours: 24)) {
        return cached;
      }
    }

    try {
      // Analyze motivation profile
      final profile = await _motivationService.analyzeMotivationProfile(userId);

      // Cache result
      _motivationCache[userId] = profile;

      return profile;
    } catch (e) {
      debugPrint('Error getting motivation profile: $e');
      return null; // Non-critical, continue without it
    }
  }

  /// Determine optimal pedagogy style using decision matrix
  Future<PedagogyStyle> _determinePedagogyStyle({
    required EmotionalState emotionalState,
    required CognitiveMetrics cognitiveMetrics,
    required String learningStyle,
  }) async {
    // Decision matrix based on emotional + cognitive state

    // Handle negative emotions with supportive pedagogy
    if ([EmotionType.frustrated, EmotionType.confused, EmotionType.anxious]
        .contains(emotionalState.emotion)) {
      return PedagogyStyle.forFrustrated();
    }

    // Handle cognitive overload with simplified approach
    if (cognitiveMetrics.load == CognitiveLoad.high ||
        cognitiveMetrics.fatigueScore > 0.7) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.simple,
        tone: Tone.encouraging,
        approach: Approach.stepByStep,
        exampleCount: 3,
        visualAids: true,
        breakDownSteps: true,
        encouragementFrequency: EncouragementFrequency.high,
        suggestBreak: true,
      );
    }

    // Handle confusion with clear explanations
    if (emotionalState.emotion == EmotionType.confused) {
      return PedagogyStyle.forConfused();
    }

    // Handle boredom with challenging content
    if (emotionalState.emotion == EmotionType.bored) {
      return PedagogyStyle.forBored();
    }

    // Engaged state - match their flow
    if (emotionalState.emotion == EmotionType.engaged) {
      return const PedagogyStyle(
        complexity: ComplexityLevel.intermediate,
        tone: Tone.friendly,
        approach: Approach.socratic,
        exampleCount: 2,
        visualAids: true,
        breakDownSteps: false,
        encouragementFrequency: EncouragementFrequency.medium,
      );
    }

    // Tired state
    if (emotionalState.emotion == EmotionType.tired) {
      return PedagogyStyle.forTired();
    }

    // Confident state
    if (emotionalState.emotion == EmotionType.confident) {
      return PedagogyStyle.forConfident();
    }

    // Default balanced approach
    return PedagogyStyle.balanced();
  }

  /// Generate adaptive content using pedagogy service
  Future<String> _generateAdaptiveContent({
    required String sessionId,
    required PedagogyStyle pedagogyStyle,
    required EmotionalState emotionalState,
    required CognitiveMetrics cognitiveMetrics,
    required List<String> concepts,
  }) async {
    if (concepts.isEmpty) {
      return 'Ready to continue your learning journey!';
    }

    try {
      final explanation = await _pedagogyService.generateExplanation(
        concept: concepts.first,
        userId: 'user', // Could be extracted
        sessionId: sessionId,
      );

      return explanation.content;
    } catch (e) {
      debugPrint('Error generating adaptive content: $e');
      return 'Let\'s explore ${concepts.first} together.';
    }
  }

  /// Update memory graph with performance data
  Future<List<String>> _updateMemoryGraph({
    required String userId,
    required List<String> concepts,
    required double performance,
  }) async {
    try {
      // Record exposure for each concept
      for (final concept in concepts) {
        await _memoryService.recordConceptExposure(
          userId: userId,
          conceptId: concept,
          conceptName: concept,
          understood: performance > 0.6,
          performanceScore: performance,
        );
      }

      // Get concepts due for review
      final dueNodes = await _memoryService.getConceptsDueForReview(userId);
      return dueNodes.map((node) => node.conceptId).toList();
    } catch (e) {
      debugPrint('Error updating memory graph: $e');
      return [];
    }
  }

  /// Generate personalized encouragement
  Future<String> _generateEncouragement({
    required String userId,
    required EmotionalState emotionalState,
    MotivationProfile? motivationProfile,
    double performance = 0.5,
  }) async {
    if (motivationProfile != null) {
      try {
        return await _motivationService.generateEncouragement(
          userId: userId,
          emotion: emotionalState,
          recentPerformance: performance,
        );
      } catch (e) {
        debugPrint('Error generating encouragement: $e');
        // Fall through to fallback
      }
    }

    // Fallback emotion-based encouragement
    switch (emotionalState.emotion) {
      case EmotionType.frustrated:
        return 'Take a deep breath. Every expert was once a beginner. 🌟';
      case EmotionType.confused:
        return 'It\'s okay to be confused - that means you\'re learning! 💡';
      case EmotionType.anxious:
        return 'You\'re doing great! One step at a time. 🌱';
      case EmotionType.bored:
        return 'Ready for a challenge? Let\'s level up! 🚀';
      case EmotionType.engaged:
        return 'Love your focus! Keep up the amazing work! ⭐';
      case EmotionType.confident:
        return 'Your confidence is well-earned! Excellent progress! 🏆';
      case EmotionType.excited:
        return 'Your enthusiasm is contagious! Let\'s keep this momentum! 🎉';
      case EmotionType.overwhelmed:
        return 'Let\'s break this down into smaller steps. You\'ve got this! 💪';
      case EmotionType.tired:
        return 'You\'re working hard! Consider taking a short break. 🌙';
    }
  }

  /// Generate actionable recommendations
  List<String> _generateRecommendations({
    required EmotionalState emotionalState,
    required CognitiveMetrics cognitiveMetrics,
    required List<String> conceptsDue,
  }) {
    final recommendations = <String>[];

    // Cognitive load recommendations
    if (cognitiveMetrics.fatigueScore > 0.7) {
      recommendations.add('🛑 Take a 10-minute break to recharge');
      recommendations.add('💧 Stay hydrated and stretch');
    } else if (cognitiveMetrics.fatigueScore > 0.5) {
      recommendations.add('⏸️ Consider a short 5-minute break soon');
    }

    // Emotional state recommendations
    if (emotionalState.emotion == EmotionType.frustrated) {
      recommendations.add('🎯 Try a simpler practice problem first');
      recommendations.add('👥 Consider joining a study group');
    } else if (emotionalState.emotion == EmotionType.confused) {
      recommendations.add('📖 Review the fundamentals of this topic');
      recommendations.add('🎥 Watch a video explanation');
    } else if (emotionalState.emotion == EmotionType.bored) {
      recommendations.add('⚡ Try a challenge problem');
      recommendations.add('🏆 Compete in a quick battle');
    }

    // Spaced repetition recommendations
    if (conceptsDue.isNotEmpty) {
      final count = conceptsDue.length;
      recommendations.add(
          '📝 You have $count concept${count > 1 ? 's' : ''} due for review');
      if (count <= 3) {
        for (final concept in conceptsDue) {
          recommendations.add('   • Review: $concept');
        }
      }
    }

    // Recommended actions from emotional state
    final action = emotionalState.recommendedAction;
    switch (action) {
      case RecommendedAction.takeBreak:
        if (!recommendations.any((r) => r.contains('break'))) {
          recommendations.add('⏸️ Time for a short break');
        }
        break;
      case RecommendedAction.simplify:
        recommendations.add('📚 Switch to simpler material');
        break;
      case RecommendedAction.provideHint:
        recommendations.add('💡 Need a hint? Ask for help!');
        break;
      case RecommendedAction.increaseChallenge:
        recommendations.add('⬆️ Ready for harder challenges');
        break;
      case RecommendedAction.encourage:
        // Already handled separately
        break;
      case RecommendedAction.reviewFundamentals:
        recommendations.add('� Revisit the basics');
        break;
      case RecommendedAction.celebrateProgress:
        recommendations.add('🎉 Great progress! Keep it up!');
        break;
      case RecommendedAction.continue_:
        // No action needed
        break;
    }

    return recommendations;
  }

  /// Log adaptation to Firestore for analytics
  Future<void> _logAdaptation({
    required String userId,
    required String sessionId,
    required EmotionalState emotionalState,
    required CognitiveMetrics cognitiveMetrics,
    required PedagogyStyle pedagogyStyle,
    required int processingTime,
  }) async {
    try {
      await _firestore.collection('ceat_adaptations').add({
        'user_id': userId,
        'session_id': sessionId,
        'emotional_state': emotionalState.emotion.toString(),
        'cognitive_load': cognitiveMetrics.load.toString(),
        'fatigue_score': cognitiveMetrics.fatigueScore,
        'pedagogy_complexity': pedagogyStyle.complexity.toString(),
        'pedagogy_tone': pedagogyStyle.tone.toString(),
        'pedagogy_approach': pedagogyStyle.approach.toString(),
        'processing_time_ms': processingTime,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error logging adaptation: $e');
      // Non-critical, don't throw
    }
  }

  /// Create graceful fallback response on error
  AdaptiveResponse _createFallbackResponse(
    String userId,
    String sessionId,
    String error,
  ) {
    return AdaptiveResponse(
      content: 'Let\'s continue learning together!',
      encouragement: 'You\'re doing great! Keep going! 💪',
      recommendations: [
        '📚 Continue with your current pace',
        '💡 Ask questions if you need help',
      ],
      emotionalState: EmotionalState(
        emotion: EmotionType.engaged,
        confidence: 0.5,
        cognitiveLoad: CognitiveLoad.medium,
        recommendedAction: RecommendedAction.continue_,
        timestamp: DateTime.now(),
      ),
      cognitiveMetrics: CognitiveMetrics(
        load: CognitiveLoad.medium,
        fatigueScore: 0.5,
        sessionDuration: Duration.zero,
        attentionSpanRemaining: Duration(minutes: 30),
        indicators: [],
        recommendation: 'Continue at current pace',
        timestamp: DateTime.now(),
      ),
      pedagogyStyle: PedagogyStyle.balanced(),
      motivationProfile: null,
      conceptsDueForReview: [],
      metadata: {
        'error': error,
        'fallback': true,
      },
    );
  }

  /// Clear caches (useful for testing or memory management)
  void clearCaches() {
    _emotionCache.clear();
    _cognitiveCache.clear();
    _motivationCache.clear();
  }

  /// Get engine statistics
  Map<String, dynamic> getEngineStats() {
    return {
      'emotion_cache_size': _emotionCache.length,
      'cognitive_cache_size': _cognitiveCache.length,
      'motivation_cache_size': _motivationCache.length,
      'cache_expiration_minutes': _cacheExpiration.inMinutes,
    };
  }
}
