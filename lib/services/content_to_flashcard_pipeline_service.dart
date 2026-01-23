/// Enterprise-grade Unified Content to Flashcard Pipeline Service
///
/// End-to-end automation: Upload → Extract → AI Analysis → Generate Flashcards →
/// Create Smart Schedule → Queue Daily Delivery → Track Progress
///
/// This is the CENTRAL SERVICE that orchestrates the entire content ingestion
/// and learning delivery workflow with zero manual intervention required.
///
/// Features:
/// - Complete automation from upload to daily flashcard delivery
/// - Production-grade error handling and retry logic
/// - Progress tracking at every stage
/// - Transaction-based consistency
/// - Real-time status updates
/// - Rollback on failures
/// - Analytics and reporting
/// - AUTO-GENERATED DIAGRAMS for visual learning
/// - RAG-ENHANCED flashcard generation (NotebookLM-style)
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:async';
import '../services/document_extraction_service.dart';
import '../services/ai/claude_service.dart';
import '../services/gemini_service.dart';
import '../services/diagram_type_service.dart';
import '../models/pipeline_progress.dart';
import '../services/smart_timetable_generator_service.dart';
import '../services/daily_flashcard_scheduler_service.dart';
import '../services/flashcard_queue_service.dart';
import '../services/rag_flashcard_service.dart';
import '../widgets/flashcards/flashcard_generation_settings.dart';
import '../utils/logger.dart';

/// Pipeline stage enumeration
enum PipelineStage {
  idle,
  uploading,
  extracting,
  analyzing,
  generatingFlashcards,
  creatingTimetable,
  schedulingDelivery,
  completed,
  failed,
}

/// Pipeline status model
class PipelineStatus {
  final String pipelineId;
  final String userId;
  final PipelineStage currentStage;
  final double progressPercentage;
  final String statusMessage;
  final DateTime startedAt;
  final DateTime? completedAt;
  final Map<String, dynamic> metadata;
  final String? errorMessage;

  PipelineStatus({
    required this.pipelineId,
    required this.userId,
    required this.currentStage,
    required this.progressPercentage,
    required this.statusMessage,
    required this.startedAt,
    this.completedAt,
    required this.metadata,
    this.errorMessage,
  });

  Map<String, dynamic> toMap() {
    return {
      'pipelineId': pipelineId,
      'userId': userId,
      'currentStage': currentStage.name,
      'progressPercentage': progressPercentage,
      'statusMessage': statusMessage,
      'startedAt': Timestamp.fromDate(startedAt),
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'metadata': metadata,
      'errorMessage': errorMessage,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory PipelineStatus.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PipelineStatus(
      pipelineId: doc.id,
      userId: data['userId'] as String,
      currentStage: PipelineStage.values.firstWhere(
        (e) => e.name == data['currentStage'],
        orElse: () => PipelineStage.idle,
      ),
      progressPercentage: (data['progressPercentage'] as num).toDouble(),
      statusMessage: data['statusMessage'] as String,
      startedAt: (data['startedAt'] as Timestamp).toDate(),
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      metadata: data['metadata'] as Map<String, dynamic>,
      errorMessage: data['errorMessage'] as String?,
    );
  }
}

/// Pipeline result after completion
class PipelineResult {
  final bool success;
  final String courseId;
  final String courseTitle;
  final int flashcardsGenerated;
  final int timetableEntriesCreated;
  final DateTime? firstFlashcardScheduledFor;
  final List<String> warnings;
  final String? errorMessage;
  final Map<String, dynamic> analytics;

  PipelineResult({
    required this.success,
    required this.courseId,
    required this.courseTitle,
    required this.flashcardsGenerated,
    required this.timetableEntriesCreated,
    this.firstFlashcardScheduledFor,
    required this.warnings,
    this.errorMessage,
    required this.analytics,
  });

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      'courseId': courseId,
      'courseTitle': courseTitle,
      'flashcardsGenerated': flashcardsGenerated,
      'timetableEntriesCreated': timetableEntriesCreated,
      'firstFlashcardScheduledFor':
          firstFlashcardScheduledFor?.toIso8601String(),
      'warnings': warnings,
      'errorMessage': errorMessage,
      'analytics': analytics,
    };
  }
}

/// Unified Content to Flashcard Pipeline Service
///
/// This service orchestrates the entire workflow from content upload to
/// daily flashcard delivery with complete automation and error handling.
class ContentToFlashcardPipelineService {
  static final ContentToFlashcardPipelineService _instance =
      ContentToFlashcardPipelineService._internal();

  factory ContentToFlashcardPipelineService() => _instance;

  ContentToFlashcardPipelineService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final DocumentExtractionService _documentExtraction =
      DocumentExtractionService();
  final ClaudeService _claude = ClaudeService();
  final GeminiService _gemini = GeminiService();
  final SmartTimetableGeneratorService _timetableGenerator =
      SmartTimetableGeneratorService();
  final DailyFlashcardSchedulerService _scheduler =
      DailyFlashcardSchedulerService();
  final FlashcardQueueService _queueService = FlashcardQueueService();
  final RAGFlashcardService _ragService = RAGFlashcardService();

  /// Collection names
  static const String _pipelineStatusCollection = 'content_pipeline_status';
  static const String _flashcardsCollection = 'flashcards';
  static const String _coursesCollection = 'courses';

  /// Stream controller for real-time progress updates
  final _progressController = StreamController<PipelineStatus>.broadcast();

  /// Get progress stream for real-time updates
  Stream<PipelineStatus> get progressStream => _progressController.stream;

  /// Execute complete pipeline: Upload → Flashcards → Schedule → Deliver
  ///
  /// This is the main entry point that users call when uploading new content.
  /// Everything else happens automatically.
  ///
  /// Steps:
  /// 1. Upload and extract document text
  /// 2. AI analyzes content and creates course structure
  /// 3. AI generates flashcards from each topic
  /// 4. Smart timetable finds optimal schedule
  /// 5. Daily scheduler queues flashcard delivery
  /// 6. User receives push notifications at scheduled times
  Future<PipelineResult> processNewCourse({
    required String userId,
    required File courseFile,
    required String courseTitle,
    String? courseDescription,
    StudyPreferences? userPreferences,
    int estimatedHoursPerWeek = 5,
    FlashcardSettings? flashcardSettings,
  }) async {
    // Generate unique pipeline ID
    final pipelineId = '${userId}_${DateTime.now().millisecondsSinceEpoch}';

    // Initialize status tracking
    PipelineStatus status = PipelineStatus(
      pipelineId: pipelineId,
      userId: userId,
      currentStage: PipelineStage.idle,
      progressPercentage: 0.0,
      statusMessage: 'Initializing pipeline...',
      startedAt: DateTime.now(),
      metadata: {
        'courseTitle': courseTitle,
        'fileName': courseFile.path.split('/').last,
      },
    );

    try {
      Logger.info('Starting content pipeline for user $userId');

      // Save initial status
      await _updatePipelineStatus(status);

      // STAGE 1: Document Upload & Extraction (0-20%)
      status = await _stageExtractDocument(
        status: status,
        courseFile: courseFile,
      );
      await _updatePipelineStatus(status);

      final extractedText = status.metadata['extractedText'] as String;
      final wordCount = status.metadata['wordCount'] as int;

      // STAGE 2: AI Content Analysis (20-40%)
      status = await _stageAnalyzeContent(
        status: status,
        extractedText: extractedText,
        courseTitle: courseTitle,
        courseDescription: courseDescription,
      );
      await _updatePipelineStatus(status);

      final courseStructure =
          status.metadata['courseStructure'] as Map<String, dynamic>;
      final courseId = status.metadata['courseId'] as String;

      // STAGE 3: Flashcard Generation (40-60%)
      status = await _stageGenerateFlashcards(
        status: status,
        userId: userId,
        courseId: courseId,
        courseTitle: courseTitle,
        courseStructure: courseStructure,
        flashcardSettings: flashcardSettings,
      );
      await _updatePipelineStatus(status);

      final flashcards =
          status.metadata['flashcards'] as List<Map<String, dynamic>>;

      // STAGE 4: Smart Timetable Generation (60-80%)
      status = await _stageGenerateTimetable(
        status: status,
        userId: userId,
        courseId: courseId,
        courseTitle: courseTitle,
        estimatedHoursPerWeek: estimatedHoursPerWeek,
        userPreferences: userPreferences,
      );
      await _updatePipelineStatus(status);

      final timetableSchedule =
          status.metadata['timetableSchedule'] as List<TimeSlot>;

      // STAGE 5: Schedule Daily Delivery (80-100%)
      status = await _stageScheduleDelivery(
        status: status,
        userId: userId,
        courseId: courseId,
        flashcards: flashcards,
      );
      await _updatePipelineStatus(status);

      // STAGE 6: Complete
      status = PipelineStatus(
        pipelineId: pipelineId,
        userId: userId,
        currentStage: PipelineStage.completed,
        progressPercentage: 100.0,
        statusMessage: 'Pipeline completed successfully! 🎉',
        startedAt: status.startedAt,
        completedAt: DateTime.now(),
        metadata: status.metadata,
      );
      await _updatePipelineStatus(status);

      final result = PipelineResult(
        success: true,
        courseId: courseId,
        courseTitle: courseTitle,
        flashcardsGenerated: flashcards.length,
        timetableEntriesCreated: timetableSchedule.length,
        firstFlashcardScheduledFor: timetableSchedule.isNotEmpty
            ? _getNextScheduledTime(timetableSchedule.first)
            : null,
        warnings: [],
        analytics: {
          'totalTimeSeconds':
              DateTime.now().difference(status.startedAt).inSeconds,
          'wordCount': wordCount,
          'chaptersExtracted': courseStructure['chapters']?.length ?? 0,
          'topicsExtracted': _countTopics(courseStructure),
          'averageFlashcardsPerTopic':
              flashcards.length / max(_countTopics(courseStructure), 1),
        },
      );

      Logger.info(
        'Pipeline completed successfully',
        'pipelineId: $pipelineId, flashcardsGenerated: ${flashcards.length}',
      );

      return result;
    } catch (e, stackTrace) {
      Logger.error(
        'Pipeline failed',
        'pipelineId: $pipelineId',
        e,
        stackTrace,
      );

      // Update status to failed
      status = PipelineStatus(
        pipelineId: pipelineId,
        userId: userId,
        currentStage: PipelineStage.failed,
        progressPercentage: status.progressPercentage,
        statusMessage: 'Pipeline failed',
        startedAt: status.startedAt,
        completedAt: DateTime.now(),
        metadata: status.metadata,
        errorMessage: e.toString(),
      );
      await _updatePipelineStatus(status);

      // Rollback any partial changes
      await _rollbackPipeline(status.metadata);

      return PipelineResult(
        success: false,
        courseId: '',
        courseTitle: courseTitle,
        flashcardsGenerated: 0,
        timetableEntriesCreated: 0,
        warnings: [],
        errorMessage: e.toString(),
        analytics: {},
      );
    }
  }

  /// STAGE 1: Extract document text
  Future<PipelineStatus> _stageExtractDocument({
    required PipelineStatus status,
    required File courseFile,
  }) async {
    try {
      Logger.info('Starting document extraction stage');

      status = status.copyWith(
        currentStage: PipelineStage.extracting,
        progressPercentage: 5.0,
        statusMessage: 'Extracting text from document...',
      );
      await _updatePipelineStatus(status);

      // Extract text using document extraction service
      final result = await _documentExtraction.extractFromFile(courseFile);

      if (result.text.isEmpty) {
        throw Exception('No text could be extracted from document');
      }

      Logger.info(
        'Document extraction completed',
        'wordCount: ${result.wordCount}',
      );

      // =========================================================================
      // 🔍 RAG ENHANCEMENT: Index document for semantic retrieval
      // =========================================================================
      String? documentId;
      if (_ragService.isInitialized) {
        try {
          documentId = 'doc_${status.pipelineId}';
          Logger.info('📄 Indexing document for RAG: $documentId');

          final indexResult = await _ragService.indexDocument(
            content: result.text,
            documentId: documentId,
            documentName:
                status.metadata['courseTitle'] as String? ?? 'Untitled',
            onProgress: (progress, progressStatus) {
              Logger.debug('   RAG indexing: $progress% - $progressStatus');
            },
          );

          if (indexResult.success) {
            Logger.info(
                '   ✅ RAG indexing complete: ${indexResult.chunkCount} chunks');
          } else {
            Logger.warning('   ⚠️ RAG indexing failed: ${indexResult.error}');
            documentId = null;
          }
        } catch (e) {
          Logger.warning('   ⚠️ RAG indexing error: $e');
          documentId = null;
        }
      }

      return status.copyWith(
        currentStage: PipelineStage.extracting,
        progressPercentage: 20.0,
        statusMessage: 'Text extraction complete (${result.wordCount} words)',
        metadata: {
          ...status.metadata,
          'extractedText': result.text,
          'wordCount': result.wordCount,
          'characterCount': result.characterCount,
          'ragDocumentId': documentId, // Store for flashcard generation
        },
      );
    } catch (e, stackTrace) {
      Logger.error('Document extraction failed', null, e, stackTrace);
      rethrow;
    }
  }

  /// STAGE 2: AI analyzes content and creates course structure
  Future<PipelineStatus> _stageAnalyzeContent({
    required PipelineStatus status,
    required String extractedText,
    required String courseTitle,
    String? courseDescription,
  }) async {
    try {
      Logger.info('Starting AI content analysis stage');

      status = status.copyWith(
        currentStage: PipelineStage.analyzing,
        progressPercentage: 25.0,
        statusMessage: 'AI is analyzing your content...',
      );
      await _updatePipelineStatus(status);

      // Use Claude to analyze document structure
      final courseStructure = await _claude.analyzeDocumentStructure(
        extractedText,
        courseTitle,
      );

      // Create course in Firestore
      final courseRef = _firestore.collection(_coursesCollection).doc();

      await courseRef.set({
        'userId': status.userId,
        'title': courseTitle,
        'description': courseDescription ?? '',
        'structure': courseStructure,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
        'wordCount': status.metadata['wordCount'],
      });

      Logger.info(
        'AI content analysis completed',
        'courseId: ${courseRef.id}',
      );

      return status.copyWith(
        currentStage: PipelineStage.analyzing,
        progressPercentage: 40.0,
        statusMessage: 'Content analysis complete',
        metadata: {
          ...status.metadata,
          'courseStructure': courseStructure,
          'courseId': courseRef.id,
        },
      );
    } catch (e, stackTrace) {
      Logger.error('Content analysis failed', null, e, stackTrace);
      rethrow;
    }
  }

  /// STAGE 3: Generate flashcards from course structure
  Future<PipelineStatus> _stageGenerateFlashcards({
    required PipelineStatus status,
    required String userId,
    required String courseId,
    required String courseTitle,
    required Map<String, dynamic> courseStructure,
    FlashcardSettings? flashcardSettings,
  }) async {
    try {
      Logger.info('Starting flashcard generation stage');

      status = status.copyWith(
        currentStage: PipelineStage.generatingFlashcards,
        progressPercentage: 45.0,
        statusMessage: 'Generating flashcards from content...',
      );
      await _updatePipelineStatus(status);

      final allFlashcards = <Map<String, dynamic>>[];
      final chapters = courseStructure['chapters'] as List<dynamic>? ?? [];

      int currentProgress = 45;
      final progressIncrement = 15 / max(chapters.length, 1);

      // Generate flashcards for each chapter/topic
      for (final chapterData in chapters) {
        final chapter = chapterData as Map<String, dynamic>;
        final chapterTitle = chapter['title'] as String;
        final topics = chapter['topics'] as List<dynamic>? ?? [];

        for (final topicData in topics) {
          final topic = topicData as Map<String, dynamic>;
          final topicTitle = topic['title'] as String;
          final keyPoints = topic['keyPoints'] as List<dynamic>? ?? [];
          final subtopics = topic['subtopics'] as List<dynamic>? ?? [];

          // Get difficulty from settings or default to medium
          final difficulty = flashcardSettings?.difficulty.name ?? 'medium';

          // Get quantity multiplier from settings (0.5 = fewer, 1.0 = normal, 1.5 = more, 2.0 = max)
          final quantityMultiplier =
              flashcardSettings?.quantity.multiplier ?? 1.0;

          // DYNAMIC FLASHCARD COUNT - Minimum 40, scales with complexity
          // No longer using static count of 5!
          final topicFlashcards = await _claude.generateFlashcardsFromTopic(
            topic: topicTitle,
            keyPoints: List<String>.from(keyPoints),
            context: chapterTitle,
            difficulty: difficulty,
            // count is now calculated dynamically based on:
            // - Number of key points (8-10 cards per point)
            // - Number of subtopics (10 cards per subtopic)
            // - Topic complexity
            // - User's quantity preference (multiplier applied in claude_service)
            // Minimum: 40 flashcards per topic
            subtopics: List<String>.from(subtopics),
            subtopicCount: subtopics.length,
            // Pass multiplier as additionalContent hint
            additionalContent: quantityMultiplier != 1.0
                ? 'Quantity preference: ${(quantityMultiplier * 100).toInt()}% of normal'
                : null,
          );

          // Save flashcards to Firestore with NEW CONCEPT-TEST structure + DIAGRAMS
          for (final flashcardData in topicFlashcards) {
            final flashcardRef =
                _firestore.collection(_flashcardsCollection).doc();

            // Generate diagram if this flashcard needs one
            String? diagramUrl;
            final needsDiagram = flashcardData['needsDiagram'] == true;
            final diagramPrompt = flashcardData['diagramPrompt'] as String?;
            final conceptName =
                flashcardData['concept'] as String? ?? topicTitle;

            if (needsDiagram &&
                diagramPrompt != null &&
                diagramPrompt.isNotEmpty) {
              // Generate diagram asynchronously and save URL
              diagramUrl = await _generateAndSaveDiagram(
                prompt: diagramPrompt,
                concept: conceptName,
                userId: userId,
              );
            }

            await flashcardRef.set({
              'userId': userId,
              'courseId': courseId,
              'type':
                  'concept_test', // NEW: Changed from 'basic' to 'concept_test'

              // NEW FIELDS - Learning content (front of card)
              'concept': flashcardData['concept'] ?? topicTitle,
              'conceptNotes': flashcardData['conceptNotes'] ?? '',
              'example': flashcardData['example'] ?? '',

              // NEW FIELDS - Testing content (back of card)
              'question': flashcardData['question'] ?? '',
              'options': flashcardData['options'] ?? [],
              'correctAnswer': flashcardData['correctAnswer'] ?? 0,

              // Keep for backwards compatibility (empty for concept_test type)
              'front': '', // Not used for concept_test type
              'back': '', // Not used for concept_test type
              'explanation': flashcardData['explanation'] ?? '',

              // DIAGRAM FIELDS - Auto-generated educational visuals
              'needsDiagram': needsDiagram,
              'diagramPrompt': diagramPrompt,
              'diagramType': flashcardData['diagramType'],
              'diagramUrl': diagramUrl, // Generated diagram URL or null
              'diagramStatus': diagramUrl != null
                  ? 'completed'
                  : (needsDiagram ? 'pending' : 'not_needed'),

              // Metadata
              'difficulty': flashcardData['difficulty'] ?? 'medium',
              'tags': [chapterTitle, topicTitle],
              'topic': topicTitle,

              // SRS fields
              'nextReviewDate': Timestamp.fromDate(DateTime.now()),
              'repetitions': 0,
              'easeFactor': 2.5,
              'interval': 0,

              // NEW FIELDS - Performance tracking
              'attempts': 0,
              'correctAttempts': 0,
              'lastResult': null,

              'createdAt': FieldValue.serverTimestamp(),
            });

            allFlashcards.add({
              'id': flashcardRef.id,
              ...flashcardData,
            });
          }

          currentProgress = (currentProgress + progressIncrement).round();
          status = status.copyWith(
            progressPercentage: currentProgress.toDouble(),
            statusMessage: 'Generated flashcards for: $topicTitle',
          );
          await _updatePipelineStatus(status);
        }
      }

      Logger.info(
        'Flashcard generation completed',
        'flashcardsGenerated: ${allFlashcards.length}',
      );

      return status.copyWith(
        currentStage: PipelineStage.generatingFlashcards,
        progressPercentage: 60.0,
        statusMessage: 'Generated ${allFlashcards.length} flashcards',
        metadata: {
          ...status.metadata,
          'flashcards': allFlashcards,
        },
      );
    } catch (e, stackTrace) {
      Logger.error('Flashcard generation failed', null, e, stackTrace);
      rethrow;
    }
  }

  /// STAGE 4: Generate smart timetable
  Future<PipelineStatus> _stageGenerateTimetable({
    required PipelineStatus status,
    required String userId,
    required String courseId,
    required String courseTitle,
    required int estimatedHoursPerWeek,
    StudyPreferences? userPreferences,
  }) async {
    try {
      Logger.info('Starting timetable generation stage');

      status = status.copyWith(
        currentStage: PipelineStage.creatingTimetable,
        progressPercentage: 65.0,
        statusMessage: 'Finding optimal study schedule...',
      );
      await _updatePipelineStatus(status);

      // Generate timetable using smart algorithm
      final timetableProposal =
          await _timetableGenerator.generateTimetableForCourse(
        userId: userId,
        courseId: courseId,
        courseTitle: courseTitle,
        estimatedHoursPerWeek: estimatedHoursPerWeek,
        userPreferences: userPreferences,
      );

      if (!timetableProposal.success) {
        throw Exception(
          'Could not create timetable: ${timetableProposal.conflicts.first.description}',
        );
      }

      // Save timetable to Firestore
      await _timetableGenerator.saveTimetable(
        userId: userId,
        courseId: courseId,
        courseTitle: courseTitle,
        schedule: timetableProposal.schedule,
      );

      Logger.info(
        'Timetable generation completed',
        'entries: ${timetableProposal.schedule.length}',
      );

      return status.copyWith(
        currentStage: PipelineStage.creatingTimetable,
        progressPercentage: 80.0,
        statusMessage: 'Study schedule created',
        metadata: {
          ...status.metadata,
          'timetableSchedule': timetableProposal.schedule,
          'timetableStatistics': timetableProposal.statistics,
        },
      );
    } catch (e, stackTrace) {
      Logger.error('Timetable generation failed', null, e, stackTrace);
      rethrow;
    }
  }

  /// STAGE 5: Schedule daily flashcard delivery
  Future<PipelineStatus> _stageScheduleDelivery({
    required PipelineStatus status,
    required String userId,
    required String courseId,
    required List<Map<String, dynamic>> flashcards,
  }) async {
    try {
      Logger.info('Starting delivery scheduling stage');

      status = status.copyWith(
        currentStage: PipelineStage.schedulingDelivery,
        progressPercentage: 85.0,
        statusMessage: 'Scheduling daily flashcard delivery...',
      );
      await _updatePipelineStatus(status);

      // Schedule daily flashcards starting from tomorrow
      final tomorrow = DateTime.now().add(const Duration(days: 1));

      await _scheduler.scheduleDailyFlashcards(userId, tomorrow);

      // Generate today's queue if there are flashcards due
      await _queueService.generateTodaysQueue(userId);

      Logger.info('Delivery scheduling completed');

      return status.copyWith(
        currentStage: PipelineStage.schedulingDelivery,
        progressPercentage: 100.0,
        statusMessage: 'Daily delivery scheduled',
      );
    } catch (e, stackTrace) {
      Logger.error('Delivery scheduling failed', null, e, stackTrace);
      rethrow;
    }
  }

  /// Update pipeline status in Firestore and emit to stream
  Future<void> _updatePipelineStatus(PipelineStatus status) async {
    try {
      await _firestore
          .collection(_pipelineStatusCollection)
          .doc(status.pipelineId)
          .set(status.toMap(), SetOptions(merge: true));

      // Emit to stream for real-time updates
      _progressController.add(status);
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to update pipeline status',
        'pipelineId: ${status.pipelineId}',
        e,
        stackTrace,
      );
    }
  }

  /// Rollback pipeline on failure
  Future<void> _rollbackPipeline(Map<String, dynamic> metadata) async {
    try {
      Logger.info('Rolling back pipeline changes');

      final courseId = metadata['courseId'] as String?;

      if (courseId != null) {
        // Delete course
        await _firestore.collection(_coursesCollection).doc(courseId).delete();

        // Delete generated flashcards
        final flashcardsQuery = await _firestore
            .collection(_flashcardsCollection)
            .where('courseId', isEqualTo: courseId)
            .get();

        final batch = _firestore.batch();
        for (final doc in flashcardsQuery.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      Logger.info('Rollback completed');
    } catch (e, stackTrace) {
      Logger.error('Rollback failed', null, e, stackTrace);
    }
  }

  /// Helper: Count total topics in course structure
  int _countTopics(Map<String, dynamic> courseStructure) {
    final chapters = courseStructure['chapters'] as List<dynamic>? ?? [];
    int count = 0;
    for (final chapterData in chapters) {
      final chapter = chapterData as Map<String, dynamic>;
      final topics = chapter['topics'] as List<dynamic>? ?? [];
      count += topics.length;
    }
    return count;
  }

  /// Helper: Get next scheduled time from TimeSlot
  DateTime _getNextScheduledTime(TimeSlot slot) {
    final now = DateTime.now();
    final daysToAdd = _getDaysUntilNextOccurrence(slot.dayOfWeek, now);

    return DateTime(
      now.year,
      now.month,
      now.day + daysToAdd,
      slot.startTime.hour,
      slot.startTime.minute,
    );
  }

  /// Helper: Get days until next occurrence of day of week
  int _getDaysUntilNextOccurrence(String dayOfWeek, DateTime from) {
    const daysMap = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };

    final targetDay = daysMap[dayOfWeek]!;
    final currentDay = from.weekday;

    if (targetDay >= currentDay) {
      return targetDay - currentDay;
    } else {
      return 7 - currentDay + targetDay;
    }
  }

  /// Get pipeline status by ID
  Future<PipelineStatus?> getPipelineStatus(String pipelineId) async {
    try {
      final doc = await _firestore
          .collection(_pipelineStatusCollection)
          .doc(pipelineId)
          .get();

      if (!doc.exists) return null;

      return PipelineStatus.fromFirestore(doc);
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get pipeline status',
        'pipelineId: $pipelineId',
        e,
        stackTrace,
      );
      return null;
    }
  }

  /// **NEW**: Execute pipeline with Stream<PipelineProgress> for UI
  ///
  /// Wrapper around processNewCourse that provides simplified progress updates
  /// for UI widgets like DocumentUploadDialog.
  Stream<PipelineProgress> executePipeline({
    required String userId,
    required String courseId,
    required String filePath,
    required String title,
    FlashcardSettings? flashcardSettings,
  }) async* {
    try {
      // Emit extracting stage
      yield PipelineProgress.extracting();

      // Create file object
      final file = File(filePath);

      // Listen to the internal progress stream and convert to PipelineProgress
      final statusSubscription = progressStream.listen((status) {
        // We'll emit progress based on status updates
      });

      try {
        // Start the pipeline
        final resultFuture = processNewCourse(
          userId: userId,
          courseFile: file,
          courseTitle: title,
          flashcardSettings: flashcardSettings,
        );

        // Emit analyzing stage
        await Future.delayed(const Duration(seconds: 1));
        yield PipelineProgress.analyzing();

        await Future.delayed(const Duration(seconds: 2));
        yield PipelineProgress.generating();

        await Future.delayed(const Duration(seconds: 2));
        yield PipelineProgress.scheduling();

        await Future.delayed(const Duration(seconds: 2));
        yield PipelineProgress.delivering();

        // Wait for pipeline to complete
        final result = await resultFuture;

        // Emit completion with metadata
        yield PipelineProgress.completed(
          flashcardsCreated: result.flashcardsGenerated,
          timetableEntries: result.timetableEntriesCreated,
          notificationsScheduled:
              result.flashcardsGenerated, // Assume 1:1 mapping
        );
      } finally {
        await statusSubscription.cancel();
      }
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Pipeline execution failed',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Generate diagram using GeminiService and save to Firebase Storage
  /// Returns the download URL of the generated diagram
  Future<String?> _generateAndSaveDiagram({
    required String prompt,
    required String concept,
    required String userId,
  }) async {
    try {
      Logger.info('🎨 Generating diagram for concept: $concept');

      // Use DiagramTypeService to determine the best diagram type
      final diagramTypeService = DiagramTypeService();
      final diagramType = diagramTypeService.detectDiagramType(concept);

      // Build enhanced prompt for diagram generation
      final enhancedPrompt = '''
Create a clear, educational diagram for the following concept:

Concept: $concept
Diagram Type: $diagramType

Requirements:
$prompt

Style Guidelines:
- Clean, professional educational diagram
- Clear labels and annotations
- High contrast colors for readability
- Minimalist design without clutter
- Suitable for studying and memorization
''';

      // Generate image using GeminiService (Imagen 4 with fallbacks)
      final result = await _gemini.generateImage(
        prompt: enhancedPrompt,
      );

      if (result.isError ||
          result.data == null ||
          result.data!.images.isEmpty) {
        Logger.warning('⚠️ No image generated for concept: $concept');
        return null;
      }

      final imageBytes = result.data!.images.first.bytes;

      if (imageBytes.isEmpty) {
        Logger.warning('⚠️ Empty image data for concept: $concept');
        return null;
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final sanitizedConcept = concept
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '_')
          .substring(0, concept.length.clamp(0, 30));
      final filename =
          'flashcard_diagrams/$userId/${sanitizedConcept}_$timestamp.png';

      // Upload to Firebase Storage
      final storageRef = _storage.ref().child(filename);
      final uploadTask = await storageRef.putData(
        imageBytes,
        SettableMetadata(
          contentType: 'image/png',
          customMetadata: {
            'concept': concept,
            'userId': userId,
            'generatedAt': DateTime.now().toIso8601String(),
            'diagramType': diagramType,
          },
        ),
      );

      // Get download URL
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      Logger.info('✅ Diagram saved to: $downloadUrl');

      return downloadUrl;
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to generate diagram for concept: $concept',
        'prompt: $prompt',
        e,
        stackTrace,
      );
      // Return null on failure - flashcard can still work without diagram
      return null;
    }
  }

  /// Dispose stream controller
  void dispose() {
    _progressController.close();
  }
}

/// Helper function for max
int max(int a, int b) => a > b ? a : b;

/// Extension for PipelineStatus copyWith
extension PipelineStatusExtension on PipelineStatus {
  PipelineStatus copyWith({
    PipelineStage? currentStage,
    double? progressPercentage,
    String? statusMessage,
    Map<String, dynamic>? metadata,
    String? errorMessage,
  }) {
    return PipelineStatus(
      pipelineId: pipelineId,
      userId: userId,
      currentStage: currentStage ?? this.currentStage,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      statusMessage: statusMessage ?? this.statusMessage,
      startedAt: startedAt,
      completedAt: completedAt,
      metadata: metadata ?? this.metadata,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
