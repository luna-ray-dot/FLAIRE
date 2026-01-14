import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Multi-Modal Review Service
///
/// Adapts content presentation to learning styles and cognitive preferences
///
/// Why This Matters:
/// - Visual learners retain 65% more with diagrams (Mayer, 2009)
/// - Auditory learners benefit from verbal explanations (Paivio, 1971)
/// - Kinesthetic learners need interactive elements (Kolb, 1984)
/// - Multi-modal encoding creates stronger memories (dual coding theory)
///
/// Features:
/// - Detect user's learning style (visual, auditory, kinesthetic, reading/writing)
/// - Generate visual aids (diagrams, charts, mind maps)
/// - Provide audio explanations (text-to-speech)
/// - Create interactive exercises (drag-and-drop, drawing, simulations)
/// - Adapt presentation based on performance
///
/// Research Basis:
/// - Mayer (2009): Multimedia learning - pictures + words > words alone
/// - Paivio (1971): Dual coding theory - verbal + visual = better memory
/// - Kolb (1984): Learning styles - different people prefer different modes
/// - Fleming (2001): VARK model - Visual, Auditory, Reading/writing, Kinesthetic
class MultiModalReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Learning style detection thresholds
  static const int _sessionsForDetection = 5;

  /// Record interaction with content
  ///
  /// Tracks which modality user engages with most
  Future<void> recordInteraction({
    required String userId,
    required String courseId,
    required String contentId,
    required ContentModality modality,
    required int durationSeconds,
    required double engagementScore, // 0-1 (completeness, interaction)
  }) async {
    try {
      Logger.info(
          '🎨 Recording interaction: ${modality.toString().split('.').last}');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('modality_interactions')
          .add({
        'contentId': contentId,
        'modality': modality.toString().split('.').last,
        'durationSeconds': durationSeconds,
        'engagementScore': engagementScore,
        'timestamp': Timestamp.now(),
      });

      Logger.info('✅ Interaction recorded');
    } catch (e, stackTrace) {
      Logger.error('Failed to record interaction: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Detect user's learning style
  ///
  /// Analyzes interaction patterns to identify preferences
  Future<LearningStyleProfile> detectLearningStyle({
    required String userId,
    required String courseId,
  }) async {
    try {
      Logger.info('🔍 Detecting learning style...');

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('modality_interactions')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      if (snapshot.docs.length < _sessionsForDetection) {
        Logger.info(
            '   Not enough data (${snapshot.docs.length}/$_sessionsForDetection sessions)');
        return LearningStyleProfile(
          primaryStyle: LearningStyle.visual,
          confidence: 0.0,
          modalityScores: {},
          needsMoreData: true,
        );
      }

      // Calculate engagement by modality
      final modalityData = <ContentModality, List<double>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final modalityStr = data['modality'] as String;
        final engagement = data['engagementScore'] as double;

        final modality = ContentModality.values.firstWhere(
          (m) => m.toString().split('.').last == modalityStr,
          orElse: () => ContentModality.text,
        );

        modalityData.putIfAbsent(modality, () => []).add(engagement);
      }

      // Calculate average engagement per modality
      final modalityScores = <ContentModality, double>{};
      for (final entry in modalityData.entries) {
        final avg = entry.value.reduce((a, b) => a + b) / entry.value.length;
        modalityScores[entry.key] = avg;
      }

      // Determine primary learning style
      final sortedModalities = modalityScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final topModality = sortedModalities.first.key;
      final topScore = sortedModalities.first.value;

      final primaryStyle = _modalityToStyle(topModality);
      final confidence = topScore;

      Logger.info(
          '✅ Learning style detected: ${primaryStyle.toString().split('.').last}');
      Logger.info('   Confidence: ${(confidence * 100).toStringAsFixed(1)}%');
      for (final entry in sortedModalities) {
        Logger.info(
            '   ${entry.key.toString().split('.').last}: ${(entry.value * 100).toStringAsFixed(1)}%');
      }

      return LearningStyleProfile(
        primaryStyle: primaryStyle,
        confidence: confidence,
        modalityScores: modalityScores,
        needsMoreData: false,
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to detect learning style: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get adaptive content recommendations
  ///
  /// Returns content types optimized for user's learning style
  Future<ContentRecommendations> getContentRecommendations({
    required String userId,
    required String courseId,
    required String topicId,
  }) async {
    try {
      Logger.info('💡 Getting content recommendations...');

      final profile =
          await detectLearningStyle(userId: userId, courseId: courseId);

      // Generate recommendations based on learning style
      final recommendations = _generateRecommendations(profile, topicId);

      Logger.info(
          '✅ Generated ${recommendations.items.length} recommendations');

      return recommendations;
    } catch (e, stackTrace) {
      Logger.error('Failed to get content recommendations: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Generate visual aid for topic
  ///
  /// Creates diagram, chart, or mind map
  Future<VisualAid> generateVisualAid({
    required String topicId,
    required String topicTitle,
    required VisualAidType type,
    required List<String> keyPoints,
  }) async {
    try {
      Logger.info(
          '🎨 Generating visual aid: ${type.toString().split('.').last}');

      // In production, this would:
      // 1. Use AI to structure content visually
      // 2. Generate SVG/image
      // 3. Store in Cloud Storage
      // 4. Return URL

      final visualAid = VisualAid(
        id: 'va_${DateTime.now().millisecondsSinceEpoch}',
        topicId: topicId,
        type: type,
        title: topicTitle,
        description: 'Visual representation of $topicTitle',
        imageUrl: 'https://placeholder.com/visual_aid', // Would be real URL
        keyElements: keyPoints,
        interactionHints: _getInteractionHints(type),
      );

      Logger.info('✅ Visual aid generated');

      return visualAid;
    } catch (e, stackTrace) {
      Logger.error('Failed to generate visual aid: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Generate audio explanation
  ///
  /// Converts text to speech with emphasis on key points
  Future<AudioExplanation> generateAudioExplanation({
    required String topicId,
    required String content,
    required List<String> keyTerms,
  }) async {
    try {
      Logger.info('🔊 Generating audio explanation...');

      // In production, this would:
      // 1. Process content for natural speech
      // 2. Emphasize key terms
      // 3. Use text-to-speech API (e.g., Google TTS)
      // 4. Store audio in Cloud Storage
      // 5. Return URL and transcript

      final audioExplanation = AudioExplanation(
        id: 'audio_${DateTime.now().millisecondsSinceEpoch}',
        topicId: topicId,
        audioUrl: 'https://placeholder.com/audio', // Would be real URL
        transcript: content,
        durationSeconds: (content.length / 10).round(), // ~10 chars/sec
        keyTermTimestamps: {}, // Would map terms to timestamps
        playbackSpeed: 1.0,
      );

      Logger.info(
          '✅ Audio explanation generated (${audioExplanation.durationSeconds}s)');

      return audioExplanation;
    } catch (e, stackTrace) {
      Logger.error('Failed to generate audio explanation: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Generate interactive exercise
  ///
  /// Creates hands-on activity
  Future<InteractiveExercise> generateInteractiveExercise({
    required String topicId,
    required InteractiveExerciseType type,
    required Map<String, dynamic> exerciseData,
  }) async {
    try {
      Logger.info(
          '🎮 Generating interactive exercise: ${type.toString().split('.').last}');

      final exercise = InteractiveExercise(
        id: 'ex_${DateTime.now().millisecondsSinceEpoch}',
        topicId: topicId,
        type: type,
        title: exerciseData['title'] as String? ?? 'Interactive Exercise',
        instructions:
            exerciseData['instructions'] as String? ?? 'Complete the exercise',
        data: exerciseData,
        estimatedMinutes: 5,
      );

      Logger.info('✅ Interactive exercise generated');

      return exercise;
    } catch (e, stackTrace) {
      Logger.error('Failed to generate interactive exercise: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get multi-modal review session
  ///
  /// Creates complete review using multiple modalities
  Future<MultiModalSession> createReviewSession({
    required String userId,
    required String courseId,
    required List<String> topicIds,
  }) async {
    try {
      Logger.info('🎯 Creating multi-modal review session...');

      final profile =
          await detectLearningStyle(userId: userId, courseId: courseId);

      final components = <SessionComponent>[];

      for (final topicId in topicIds) {
        // Add components based on learning style
        switch (profile.primaryStyle) {
          case LearningStyle.visual:
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.visual,
              estimatedMinutes: 5,
              priority: ComponentPriority.primary,
            ));
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.text,
              estimatedMinutes: 3,
              priority: ComponentPriority.secondary,
            ));
            break;

          case LearningStyle.auditory:
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.audio,
              estimatedMinutes: 6,
              priority: ComponentPriority.primary,
            ));
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.text,
              estimatedMinutes: 2,
              priority: ComponentPriority.secondary,
            ));
            break;

          case LearningStyle.kinesthetic:
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.interactive,
              estimatedMinutes: 8,
              priority: ComponentPriority.primary,
            ));
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.visual,
              estimatedMinutes: 3,
              priority: ComponentPriority.secondary,
            ));
            break;

          case LearningStyle.readingWriting:
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.text,
              estimatedMinutes: 7,
              priority: ComponentPriority.primary,
            ));
            components.add(SessionComponent(
              topicId: topicId,
              modality: ContentModality.visual,
              estimatedMinutes: 2,
              priority: ComponentPriority.secondary,
            ));
            break;
        }
      }

      final totalMinutes =
          components.map((c) => c.estimatedMinutes).reduce((a, b) => a + b);

      Logger.info('✅ Multi-modal session created');
      Logger.info('   Components: ${components.length}');
      Logger.info('   Estimated time: $totalMinutes minutes');

      return MultiModalSession(
        id: 'session_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        courseId: courseId,
        components: components,
        learningStyle: profile.primaryStyle,
        estimatedMinutes: totalMinutes,
        createdAt: DateTime.now(),
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to create review session: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ==========================================================================
  // HELPER METHODS
  // ==========================================================================

  LearningStyle _modalityToStyle(ContentModality modality) {
    switch (modality) {
      case ContentModality.visual:
        return LearningStyle.visual;
      case ContentModality.audio:
        return LearningStyle.auditory;
      case ContentModality.interactive:
        return LearningStyle.kinesthetic;
      case ContentModality.text:
        return LearningStyle.readingWriting;
      case ContentModality.video:
        return LearningStyle.visual;
    }
  }

  ContentRecommendations _generateRecommendations(
    LearningStyleProfile profile,
    String topicId,
  ) {
    final items = <RecommendationItem>[];

    switch (profile.primaryStyle) {
      case LearningStyle.visual:
        items.addAll([
          RecommendationItem(
            modality: ContentModality.visual,
            title: 'Mind Map',
            description: 'Visual overview of topic connections',
            priority: 1,
            estimatedMinutes: 5,
          ),
          RecommendationItem(
            modality: ContentModality.visual,
            title: 'Concept Diagram',
            description: 'Illustrated key concepts',
            priority: 2,
            estimatedMinutes: 4,
          ),
          RecommendationItem(
            modality: ContentModality.video,
            title: 'Animated Explanation',
            description: 'Video walkthrough',
            priority: 3,
            estimatedMinutes: 6,
          ),
        ]);
        break;

      case LearningStyle.auditory:
        items.addAll([
          RecommendationItem(
            modality: ContentModality.audio,
            title: 'Audio Lecture',
            description: 'Detailed verbal explanation',
            priority: 1,
            estimatedMinutes: 8,
          ),
          RecommendationItem(
            modality: ContentModality.audio,
            title: 'Podcast Summary',
            description: 'Key points discussion',
            priority: 2,
            estimatedMinutes: 5,
          ),
        ]);
        break;

      case LearningStyle.kinesthetic:
        items.addAll([
          RecommendationItem(
            modality: ContentModality.interactive,
            title: 'Interactive Simulation',
            description: 'Hands-on practice',
            priority: 1,
            estimatedMinutes: 10,
          ),
          RecommendationItem(
            modality: ContentModality.interactive,
            title: 'Drag & Drop Exercise',
            description: 'Build concepts by arranging elements',
            priority: 2,
            estimatedMinutes: 7,
          ),
        ]);
        break;

      case LearningStyle.readingWriting:
        items.addAll([
          RecommendationItem(
            modality: ContentModality.text,
            title: 'Detailed Notes',
            description: 'Comprehensive written explanation',
            priority: 1,
            estimatedMinutes: 10,
          ),
          RecommendationItem(
            modality: ContentModality.text,
            title: 'Summary Sheet',
            description: 'Concise key points',
            priority: 2,
            estimatedMinutes: 5,
          ),
        ]);
        break;
    }

    return ContentRecommendations(
      topicId: topicId,
      learningStyle: profile.primaryStyle,
      items: items,
      confidenceScore: profile.confidence,
    );
  }

  List<String> _getInteractionHints(VisualAidType type) {
    switch (type) {
      case VisualAidType.diagram:
        return [
          'Tap elements for details',
          'Swipe to zoom',
          'Trace connections with finger'
        ];
      case VisualAidType.mindMap:
        return [
          'Expand branches by tapping',
          'Zoom to explore',
          'Follow arrows for flow'
        ];
      case VisualAidType.flowchart:
        return [
          'Follow the path',
          'Tap steps for explanations',
          'Zoom for details'
        ];
      case VisualAidType.chart:
        return ['Tap data points', 'Swipe to compare', 'Pinch to zoom'];
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

enum ContentModality { text, visual, audio, video, interactive }

enum LearningStyle { visual, auditory, kinesthetic, readingWriting }

class LearningStyleProfile {
  final LearningStyle primaryStyle;
  final double confidence; // 0-1
  final Map<ContentModality, double> modalityScores;
  final bool needsMoreData;

  LearningStyleProfile({
    required this.primaryStyle,
    required this.confidence,
    required this.modalityScores,
    required this.needsMoreData,
  });
}

class ContentRecommendations {
  final String topicId;
  final LearningStyle learningStyle;
  final List<RecommendationItem> items;
  final double confidenceScore;

  ContentRecommendations({
    required this.topicId,
    required this.learningStyle,
    required this.items,
    required this.confidenceScore,
  });
}

class RecommendationItem {
  final ContentModality modality;
  final String title;
  final String description;
  final int priority; // 1 = highest
  final int estimatedMinutes;

  RecommendationItem({
    required this.modality,
    required this.title,
    required this.description,
    required this.priority,
    required this.estimatedMinutes,
  });
}

enum VisualAidType { diagram, mindMap, flowchart, chart }

class VisualAid {
  final String id;
  final String topicId;
  final VisualAidType type;
  final String title;
  final String description;
  final String imageUrl;
  final List<String> keyElements;
  final List<String> interactionHints;

  VisualAid({
    required this.id,
    required this.topicId,
    required this.type,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.keyElements,
    required this.interactionHints,
  });
}

class AudioExplanation {
  final String id;
  final String topicId;
  final String audioUrl;
  final String transcript;
  final int durationSeconds;
  final Map<String, int> keyTermTimestamps; // term -> second
  final double playbackSpeed;

  AudioExplanation({
    required this.id,
    required this.topicId,
    required this.audioUrl,
    required this.transcript,
    required this.durationSeconds,
    required this.keyTermTimestamps,
    required this.playbackSpeed,
  });
}

enum InteractiveExerciseType {
  dragAndDrop,
  drawing,
  simulation,
  matching,
  sorting,
}

class InteractiveExercise {
  final String id;
  final String topicId;
  final InteractiveExerciseType type;
  final String title;
  final String instructions;
  final Map<String, dynamic> data;
  final int estimatedMinutes;

  InteractiveExercise({
    required this.id,
    required this.topicId,
    required this.type,
    required this.title,
    required this.instructions,
    required this.data,
    required this.estimatedMinutes,
  });
}

class MultiModalSession {
  final String id;
  final String userId;
  final String courseId;
  final List<SessionComponent> components;
  final LearningStyle learningStyle;
  final int estimatedMinutes;
  final DateTime createdAt;

  MultiModalSession({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.components,
    required this.learningStyle,
    required this.estimatedMinutes,
    required this.createdAt,
  });
}

class SessionComponent {
  final String topicId;
  final ContentModality modality;
  final int estimatedMinutes;
  final ComponentPriority priority;

  SessionComponent({
    required this.topicId,
    required this.modality,
    required this.estimatedMinutes,
    required this.priority,
  });
}

enum ComponentPriority { primary, secondary, supplementary }
