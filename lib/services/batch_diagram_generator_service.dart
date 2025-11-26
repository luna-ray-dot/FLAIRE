import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'cache_service.dart';
import 'gemini_service.dart';
import 'user_preferences_service.dart';
import 'diagram_type_service.dart';

/// Service for batch pre-generation of diagrams
/// Supports scheduled jobs, course-level generation, and progress tracking
class BatchDiagramGeneratorService {
  final CacheService _cacheService;
  final GeminiService _geminiService;
  final UserPreferencesService _userPreferencesService;
  final DiagramTypeService _diagramTypeService;
  final FirebaseFirestore _firestore;

  // Progress tracking
  final _progressController =
      StreamController<BatchGenerationProgress>.broadcast();
  Stream<BatchGenerationProgress> get progressStream =>
      _progressController.stream;

  // Rate limiting
  static const _delayBetweenGenerations = Duration(seconds: 2);

  BatchDiagramGeneratorService({
    required CacheService cacheService,
    required GeminiService geminiService,
    required UserPreferencesService userPreferencesService,
    required DiagramTypeService diagramTypeService,
    FirebaseFirestore? firestore,
  })  : _cacheService = cacheService,
        _geminiService = geminiService,
        _userPreferencesService = userPreferencesService,
        _diagramTypeService = diagramTypeService,
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Pre-generate diagrams for an entire course
  /// Processes all lessons and topics, caching diagrams for future use
  Future<BatchGenerationResult> preGenerateCourse({
    required String courseId,
    required String userId,
    bool forceRegenerate = false,
    Function(BatchGenerationProgress)? onProgress,
  }) async {
    final startTime = DateTime.now();
    Logger.info('Starting batch generation for course: $courseId');

    try {
      // Get course data
      final courseDoc =
          await _firestore.collection('courses').doc(courseId).get();
      if (!courseDoc.exists) {
        throw Exception('Course not found: $courseId');
      }

      final courseName =
          courseDoc.data()?['name'] as String? ?? 'Unknown Course';

      // Get all lessons for this course
      final lessonsSnapshot = await _firestore
          .collection('courses')
          .doc(courseId)
          .collection('lessons')
          .orderBy('order')
          .get();

      if (lessonsSnapshot.docs.isEmpty) {
        Logger.warning('No lessons found for course: $courseId');
        return BatchGenerationResult(
          success: true,
          courseId: courseId,
          courseName: courseName,
          totalPrompts: 0,
          generated: 0,
          cached: 0,
          failed: 0,
          duration: DateTime.now().difference(startTime),
          message: 'No lessons found',
        );
      }

      // Extract all diagram prompts from lessons
      final allPrompts = <DiagramPromptData>[];
      for (final lessonDoc in lessonsSnapshot.docs) {
        final lessonData = lessonDoc.data();
        final lessonTitle = lessonData['title'] as String? ?? 'Unknown Lesson';

        // Extract prompts from lesson content
        final prompts = await _extractPromptsFromLesson(
          lessonId: lessonDoc.id,
          lessonTitle: lessonTitle,
          courseId: courseId,
        );

        allPrompts.addAll(prompts);
      }

      Logger.info('Found ${allPrompts.length} diagram prompts to generate');

      // Generate diagrams with progress tracking
      int generated = 0;
      int cached = 0;
      int failed = 0;

      for (int i = 0; i < allPrompts.length; i++) {
        final promptData = allPrompts[i];

        // Update progress
        final progress = BatchGenerationProgress(
          courseId: courseId,
          courseName: courseName,
          current: i + 1,
          total: allPrompts.length,
          currentTopic: promptData.topic,
          status: BatchGenerationStatus.generating,
          generated: generated,
          cached: cached,
          failed: failed,
        );

        _progressController.add(progress);
        onProgress?.call(progress);

        try {
          // Check if already cached (unless force regenerate)
          if (!forceRegenerate) {
            final cachedDiagram = await _cacheService.getCachedDiagram(
              promptData.prompt,
            );

            if (cachedDiagram != null) {
              Logger.debug('Diagram already cached: ${promptData.topic}');
              cached++;
              continue;
            }
          }

          // Get user preferences for styled generation
          final style = _userPreferencesService.diagramStyle;
          final complexity = _userPreferencesService.diagramComplexity;
          final colorScheme = _userPreferencesService.diagramColorScheme;
          final annotationDensity =
              _userPreferencesService.diagramAnnotationDensity;

          // Detect diagram type intelligently
          final diagramType = _diagramTypeService.detectDiagramType(
            promptData.prompt,
            subject: promptData.subject,
          );

          // Generate type-specific styled prompt using DiagramTypeService
          final styledPrompt = _diagramTypeService.generatePrompt(
            content: promptData.prompt,
            diagramType: diagramType,
            style: style,
            complexity: complexity,
            colorScheme: colorScheme,
            annotationDensity: annotationDensity,
            subject: promptData.subject,
          );

          // Generate diagram
          Logger.info(
              'Generating $diagramType diagram ${i + 1}/${allPrompts.length}: ${promptData.topic}');

          final result = await _geminiService.generateImage(
            prompt: styledPrompt,
          );

          if (result.isSuccess &&
              result.data != null &&
              result.data!.images.isNotEmpty) {
            // Cache the generated diagram
            await _cacheService.cacheDiagram(
              prompt: promptData.prompt,
              base64Data: result.data!.images.first.base64Data,
              subject: promptData.subject,
              topic: promptData.topic,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
            );

            generated++;
            Logger.info('Generated and cached diagram: ${promptData.topic}');
          } else {
            failed++;
            Logger.error('Failed to generate diagram: ${promptData.topic}');
          }

          // Rate limiting
          if (i < allPrompts.length - 1) {
            await Future.delayed(_delayBetweenGenerations);
          }
        } catch (e) {
          failed++;
          Logger.error('Error generating diagram for ${promptData.topic}: $e');
        }
      }

      // Final progress update
      final finalProgress = BatchGenerationProgress(
        courseId: courseId,
        courseName: courseName,
        current: allPrompts.length,
        total: allPrompts.length,
        currentTopic: 'Complete',
        status: BatchGenerationStatus.complete,
        generated: generated,
        cached: cached,
        failed: failed,
      );

      _progressController.add(finalProgress);
      onProgress?.call(finalProgress);

      final duration = DateTime.now().difference(startTime);

      Logger.info(
        'Batch generation complete for course $courseId:\n'
        '  Generated: $generated\n'
        '  Cached: $cached\n'
        '  Failed: $failed\n'
        '  Duration: ${duration.inMinutes}m ${duration.inSeconds % 60}s',
      );

      // Store generation record
      await _storeGenerationRecord(
        courseId: courseId,
        courseName: courseName,
        userId: userId,
        totalPrompts: allPrompts.length,
        generated: generated,
        cached: cached,
        failed: failed,
        duration: duration,
      );

      return BatchGenerationResult(
        success: failed < allPrompts.length,
        courseId: courseId,
        courseName: courseName,
        totalPrompts: allPrompts.length,
        generated: generated,
        cached: cached,
        failed: failed,
        duration: duration,
        message: failed == 0
            ? 'All diagrams generated successfully'
            : 'Completed with $failed failures',
      );
    } catch (e) {
      Logger.error('Batch generation failed for course $courseId: $e');

      final finalProgress = BatchGenerationProgress(
        courseId: courseId,
        courseName: 'Unknown',
        current: 0,
        total: 0,
        currentTopic: 'Error',
        status: BatchGenerationStatus.failed,
        generated: 0,
        cached: 0,
        failed: 0,
        error: e.toString(),
      );

      _progressController.add(finalProgress);
      onProgress?.call(finalProgress);

      return BatchGenerationResult(
        success: false,
        courseId: courseId,
        courseName: 'Unknown',
        totalPrompts: 0,
        generated: 0,
        cached: 0,
        failed: 0,
        duration: DateTime.now().difference(startTime),
        message: 'Failed: $e',
      );
    }
  }

  /// Pre-generate diagrams for upcoming content (next 7 days)
  /// Useful for scheduled nightly jobs
  Future<BatchGenerationResult> preGenerateUpcoming({
    required String userId,
    int daysAhead = 7,
  }) async {
    final startTime = DateTime.now();
    Logger.info(
        'Pre-generating diagrams for next $daysAhead days for user: $userId');

    try {
      // Get user's active courses
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found: $userId');
      }

      final enrolledCourses =
          userDoc.data()?['enrolledCourses'] as List<dynamic>? ?? [];

      if (enrolledCourses.isEmpty) {
        Logger.warning('User has no enrolled courses: $userId');
        return BatchGenerationResult(
          success: true,
          courseId: 'N/A',
          courseName: 'N/A',
          totalPrompts: 0,
          generated: 0,
          cached: 0,
          failed: 0,
          duration: DateTime.now().difference(startTime),
          message: 'No enrolled courses',
        );
      }

      // Get upcoming lessons from all courses
      final endDate = DateTime.now().add(Duration(days: daysAhead));
      final allPrompts = <DiagramPromptData>[];

      for (final courseId in enrolledCourses) {
        final lessonsSnapshot = await _firestore
            .collection('courses')
            .doc(courseId as String)
            .collection('lessons')
            .where('scheduledDate',
                isLessThanOrEqualTo: Timestamp.fromDate(endDate))
            .where('scheduledDate',
                isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .orderBy('scheduledDate')
            .get();

        for (final lessonDoc in lessonsSnapshot.docs) {
          final lessonData = lessonDoc.data();
          final lessonTitle =
              lessonData['title'] as String? ?? 'Unknown Lesson';

          final prompts = await _extractPromptsFromLesson(
            lessonId: lessonDoc.id,
            lessonTitle: lessonTitle,
            courseId: courseId,
          );

          allPrompts.addAll(prompts);
        }
      }

      Logger.info('Found ${allPrompts.length} upcoming diagram prompts');

      // Use the cache service's pre-generation method
      int generated = 0;
      int cached = 0;
      int failed = 0;

      for (final promptData in allPrompts) {
        try {
          // Check if already cached
          final cachedDiagram =
              await _cacheService.getCachedDiagram(promptData.prompt);

          if (cachedDiagram != null) {
            cached++;
            continue;
          }

          // Get preferences and generate
          final style = _userPreferencesService.diagramStyle;
          final complexity = _userPreferencesService.diagramComplexity;
          final colorScheme = _userPreferencesService.diagramColorScheme;
          final annotationDensity =
              _userPreferencesService.diagramAnnotationDensity;

          // Detect diagram type intelligently
          final diagramType = _diagramTypeService.detectDiagramType(
            promptData.prompt,
            subject: promptData.subject,
          );

          // Generate type-specific styled prompt using DiagramTypeService
          final styledPrompt = _diagramTypeService.generatePrompt(
            content: promptData.prompt,
            diagramType: diagramType,
            style: style,
            complexity: complexity,
            colorScheme: colorScheme,
            annotationDensity: annotationDensity,
            subject: promptData.subject,
          );

          final result =
              await _geminiService.generateImage(prompt: styledPrompt);

          if (result.isSuccess &&
              result.data != null &&
              result.data!.images.isNotEmpty) {
            await _cacheService.cacheDiagram(
              prompt: promptData.prompt,
              base64Data: result.data!.images.first.base64Data,
              subject: promptData.subject,
              topic: promptData.topic,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
            );
            generated++;
          } else {
            failed++;
          }

          await Future.delayed(_delayBetweenGenerations);
        } catch (e) {
          failed++;
          Logger.error('Error pre-generating diagram: $e');
        }
      }

      final duration = DateTime.now().difference(startTime);

      Logger.info(
        'Upcoming content pre-generation complete:\n'
        '  Generated: $generated\n'
        '  Cached: $cached\n'
        '  Failed: $failed\n'
        '  Duration: ${duration.inMinutes}m ${duration.inSeconds % 60}s',
      );

      return BatchGenerationResult(
        success: failed < allPrompts.length,
        courseId: 'Multiple',
        courseName: 'Upcoming Content',
        totalPrompts: allPrompts.length,
        generated: generated,
        cached: cached,
        failed: failed,
        duration: duration,
        message: 'Pre-generation complete',
      );
    } catch (e) {
      Logger.error('Upcoming content pre-generation failed: $e');
      return BatchGenerationResult(
        success: false,
        courseId: 'Multiple',
        courseName: 'Upcoming Content',
        totalPrompts: 0,
        generated: 0,
        cached: 0,
        failed: 0,
        duration: DateTime.now().difference(startTime),
        message: 'Failed: $e',
      );
    }
  }

  /// Extract diagram prompts from a lesson
  Future<List<DiagramPromptData>> _extractPromptsFromLesson({
    required String lessonId,
    required String lessonTitle,
    required String courseId,
  }) async {
    final prompts = <DiagramPromptData>[];

    try {
      // Get lesson content
      final lessonDoc = await _firestore
          .collection('courses')
          .doc(courseId)
          .collection('lessons')
          .doc(lessonId)
          .get();

      if (!lessonDoc.exists) return prompts;

      final lessonData = lessonDoc.data()!;
      final subject = lessonData['subject'] as String? ?? 'Unknown';
      final content = lessonData['content'] as String? ?? '';

      // Look for diagram markers or generate based on content
      // For now, generate one diagram per major section
      final sections = content.split('\n\n');

      for (int i = 0; i < sections.length; i++) {
        final section = sections[i];

        // Skip short sections
        if (section.length < 100) continue;

        // Check if section would benefit from a diagram
        if (_shouldGenerateDiagram(section)) {
          prompts.add(DiagramPromptData(
            prompt:
                'Create an educational diagram explaining: ${section.substring(0, section.length > 200 ? 200 : section.length)}...',
            subject: subject,
            topic: '$lessonTitle - Section ${i + 1}',
            lessonId: lessonId,
          ));
        }
      }
    } catch (e) {
      Logger.error('Error extracting prompts from lesson $lessonId: $e');
    }

    return prompts;
  }

  /// Determine if content should have a diagram
  bool _shouldGenerateDiagram(String content) {
    final lowerContent = content.toLowerCase();

    // Check for keywords that indicate visual content would help
    final keywords = [
      'process',
      'structure',
      'cycle',
      'system',
      'relationship',
      'compare',
      'contrast',
      'parts',
      'components',
      'stages',
      'steps',
      'flow',
      'diagram',
      'illustration',
      'shows',
      'depicts',
    ];

    return keywords.any((keyword) => lowerContent.contains(keyword));
  }

  /// Build styled diagram prompt with user preferences
  /// Store generation record in Firestore for analytics
  Future<void> _storeGenerationRecord({
    required String courseId,
    required String courseName,
    required String userId,
    required int totalPrompts,
    required int generated,
    required int cached,
    required int failed,
    required Duration duration,
  }) async {
    try {
      await _firestore.collection('diagram_generation_logs').add({
        'courseId': courseId,
        'courseName': courseName,
        'userId': userId,
        'totalPrompts': totalPrompts,
        'generated': generated,
        'cached': cached,
        'failed': failed,
        'durationSeconds': duration.inSeconds,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'batch',
      });
    } catch (e) {
      Logger.error('Failed to store generation record: $e');
    }
  }

  /// Get batch generation history for a course
  Future<List<BatchGenerationRecord>> getGenerationHistory({
    required String courseId,
    int limit = 10,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('diagram_generation_logs')
          .where('courseId', isEqualTo: courseId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => BatchGenerationRecord.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Failed to get generation history: $e');
      return [];
    }
  }

  void dispose() {
    _progressController.close();
  }
}

/// Data class for diagram prompts
class DiagramPromptData {
  final String prompt;
  final String subject;
  final String topic;
  final String lessonId;

  DiagramPromptData({
    required this.prompt,
    required this.subject,
    required this.topic,
    required this.lessonId,
  });
}

/// Progress tracking for batch generation
class BatchGenerationProgress {
  final String courseId;
  final String courseName;
  final int current;
  final int total;
  final String currentTopic;
  final BatchGenerationStatus status;
  final int generated;
  final int cached;
  final int failed;
  final String? error;

  BatchGenerationProgress({
    required this.courseId,
    required this.courseName,
    required this.current,
    required this.total,
    required this.currentTopic,
    required this.status,
    required this.generated,
    required this.cached,
    required this.failed,
    this.error,
  });

  double get progress => total > 0 ? current / total : 0.0;
  int get percentage => (progress * 100).round();

  String get statusMessage {
    switch (status) {
      case BatchGenerationStatus.preparing:
        return 'Preparing...';
      case BatchGenerationStatus.generating:
        return 'Generating ($current/$total)';
      case BatchGenerationStatus.complete:
        return 'Complete!';
      case BatchGenerationStatus.failed:
        return 'Failed: $error';
    }
  }
}

enum BatchGenerationStatus {
  preparing,
  generating,
  complete,
  failed,
}

/// Result of batch generation
class BatchGenerationResult {
  final bool success;
  final String courseId;
  final String courseName;
  final int totalPrompts;
  final int generated;
  final int cached;
  final int failed;
  final Duration duration;
  final String message;

  BatchGenerationResult({
    required this.success,
    required this.courseId,
    required this.courseName,
    required this.totalPrompts,
    required this.generated,
    required this.cached,
    required this.failed,
    required this.duration,
    required this.message,
  });

  double get successRate =>
      totalPrompts > 0 ? (generated + cached) / totalPrompts : 0.0;
  int get successPercentage => (successRate * 100).round();

  @override
  String toString() {
    return 'BatchGenerationResult:\n'
        '  Course: $courseName ($courseId)\n'
        '  Total: $totalPrompts\n'
        '  Generated: $generated\n'
        '  Cached: $cached\n'
        '  Failed: $failed\n'
        '  Success Rate: $successPercentage%\n'
        '  Duration: ${duration.inMinutes}m ${duration.inSeconds % 60}s\n'
        '  Message: $message';
  }
}

/// Record of a batch generation run
class BatchGenerationRecord {
  final String id;
  final String courseId;
  final String courseName;
  final String userId;
  final int totalPrompts;
  final int generated;
  final int cached;
  final int failed;
  final int durationSeconds;
  final DateTime timestamp;

  BatchGenerationRecord({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.userId,
    required this.totalPrompts,
    required this.generated,
    required this.cached,
    required this.failed,
    required this.durationSeconds,
    required this.timestamp,
  });

  factory BatchGenerationRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BatchGenerationRecord(
      id: doc.id,
      courseId: data['courseId'] as String,
      courseName: data['courseName'] as String,
      userId: data['userId'] as String,
      totalPrompts: data['totalPrompts'] as int,
      generated: data['generated'] as int,
      cached: data['cached'] as int,
      failed: data['failed'] as int,
      durationSeconds: data['durationSeconds'] as int,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  double get successRate =>
      totalPrompts > 0 ? (generated + cached) / totalPrompts : 0.0;
}
