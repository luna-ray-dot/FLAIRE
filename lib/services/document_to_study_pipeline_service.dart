import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import required services
import 'document_upload_service.dart';
import 'adaptive_learning_service.dart';
import 'ai_timetable_service.dart';
import 'content_to_flashcard_pipeline_service.dart';
import 'flashcard_queue_service.dart';
import 'ai/claude_service.dart';
import 'notifications/notification_service.dart';

// Import models
import '../models/exam.dart';
import '../models/course.dart';

/// Unified pipeline service that orchestrates the complete flow:
/// Document Upload → Course Creation → Timetable Generation → Flashcard Generation → Queue Setup
///
/// This eliminates the need for users to manually trigger multiple steps.
/// ONE ACTION: Upload document → Everything ready automatically
class DocumentToStudyPipelineService {
  final DocumentUploadService _docUpload;
  final AdaptiveLearningService _adaptive;
  final AITimetableService _timetable;
  final FlashcardQueueService _queueService;
  final ClaudeService _claudeService;
  final FirebaseFirestore _firestore;

  DocumentToStudyPipelineService({
    DocumentUploadService? docUpload,
    AdaptiveLearningService? adaptive,
    required AITimetableService timetable,
    ContentToFlashcardPipelineService? flashcardPipeline,
    FlashcardQueueService? queueService,
    ClaudeService? claudeService,
    FirebaseFirestore? firestore,
  })  : _docUpload = docUpload ?? DocumentUploadService(),
        _adaptive = adaptive ?? AdaptiveLearningService(apiKey: ''),
        _timetable = timetable,
        _queueService = queueService ?? FlashcardQueueService(),
        _claudeService = claudeService ?? ClaudeService(),
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Complete pipeline: Document → Course → Timetable → Flashcards → Queue
  ///
  /// This is the main entry point for the unified pipeline.
  /// User uploads ONE document, and everything is set up automatically.
  ///
  /// [userId] - The user's ID
  /// [documentFile] - The PDF/DOCX/TXT file to process
  /// [examDate] - (OPTIONAL) When the exam is scheduled. If null, auto-generates 30 days from now
  /// [examSubject] - Subject name for the exam
  /// [studyHoursPerDay] - How many hours per day user can study (default: 2)
  /// [onProgress] - Optional callback for progress updates (0.0 to 1.0)
  ///
  /// Returns [PipelineResult] with IDs and stats
  Future<PipelineResult> processDocumentToStudy({
    required String userId,
    required File documentFile,
    DateTime? examDate, // Now OPTIONAL - will auto-generate if null
    required String examSubject,
    int studyHoursPerDay = 2,
    Function(double progress, String stage)? onProgress,
  }) async {
    try {
      // Auto-generate exam date if not provided (30 days from now)
      final effectiveExamDate =
          examDate ?? DateTime.now().add(const Duration(days: 30));

      print('🚀 Starting unified document-to-study pipeline for user: $userId');
      print('📄 Document: ${documentFile.path}');
      print(
          '📅 Exam Date: $effectiveExamDate ${examDate == null ? "(auto-generated)" : ""}');
      print('📚 Subject: $examSubject');

      // STAGE 1: Document Processing (0-20%)
      _updateProgress(onProgress, 0.0, 'Uploading and processing document...');
      print('📤 STAGE 1: Processing document...');

      final processedDoc = await _docUpload.processDocument(documentFile);
      print(
          '✅ Document processed: ${processedDoc.extractedText.length} characters extracted');

      _updateProgress(onProgress, 0.2, 'Document processed successfully');

      // STAGE 2: Course Creation (20-40%)
      _updateProgress(
          onProgress, 0.2, 'Analyzing content and creating course...');
      print('🎓 STAGE 2: Creating course from document...');

      final course = await _adaptive.analyzeDocumentsAndCreateCourse(
        userId: userId,
        documents: [
          {
            'name': processedDoc.originalFileName,
            'content': processedDoc.extractedText,
            'pages': processedDoc.pageCount,
            'wordCount': processedDoc.wordCount,
          }
        ],
        subjectName: examSubject,
      );
      print('✅ Course created: ${course.id}');
      print('   - Title: ${course.title}');
      print('   - Chapters: ${course.chapters.length}');
      print('   - Estimated Hours: ${course.estimatedHours}');

      _updateProgress(onProgress, 0.4,
          'Course created with ${course.chapters.length} chapters');

      // STAGE 3: Timetable Generation (40-60%)
      _updateProgress(
          onProgress, 0.4, 'Generating AI-powered study timetable...');
      print('📅 STAGE 3: Generating timetable...');

      // Create synthetic exam from course
      final exam = Exam(
        id: 'exam_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        title: '$examSubject Exam',
        subject: examSubject,
        totalPoints: 100,
        timeLimit: 120,
        questions: [],
        topics: _extractTopicsFromCourse(course),
        difficultyDistribution: {'easy': 40, 'medium': 40, 'hard': 20},
        instructions: 'Complete all questions to the best of your ability.',
        passingScore: 70,
        status: 'draft',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Save exam to Firestore
      await _firestore.collection('exams').doc(exam.id).set(exam.toMap());
      print('✅ Exam created: ${exam.id}');

      final timetable = await _timetable.generateTimetableFromExams(
        userId: userId,
        exams: [exam],
        studyHoursPerDay: studyHoursPerDay,
      );
      print('✅ Timetable generated: ${timetable['id']}');

      final lessons = timetable['dailyLessons'] as List? ?? [];
      print('   - Total Lessons: ${lessons.length}');
      print(
          '   - Study Period: ${_formatDate(DateTime.now())} to ${_formatDate(effectiveExamDate)}');

      _updateProgress(
          onProgress, 0.6, 'Timetable created with ${lessons.length} lessons');

      // STAGE 4: Flashcard Generation for Each Lesson (60-90%)
      _updateProgress(
          onProgress, 0.6, 'Generating flashcards for each lesson...');
      print('🎴 STAGE 4: Generating flashcards for lessons...');

      final allFlashcards = <String>[];
      final totalLessons = lessons.length;

      for (int i = 0; i < totalLessons; i++) {
        final lesson = lessons[i];
        final lessonNum = i + 1;

        print(
            '   📝 Generating flashcards for lesson $lessonNum/$totalLessons: ${lesson['topic']}');

        // Generate flashcards from lesson content
        final flashcards = await _generateFlashcardsForLesson(
          userId: userId,
          lesson: lesson,
          courseId: course.id,
        );
        allFlashcards.addAll(flashcards);

        print(
            '   ✅ Generated ${flashcards.length} flashcards for lesson $lessonNum');

        // Update progress (60% to 90% range)
        final progressInStage =
            (lessonNum / totalLessons) * 0.3; // 30% of total progress
        _updateProgress(
          onProgress,
          0.6 + progressInStage,
          'Generated flashcards for lesson $lessonNum/$totalLessons',
        );
      }

      print('✅ Total flashcards generated: ${allFlashcards.length}');
      _updateProgress(onProgress, 0.9,
          'All flashcards generated (${allFlashcards.length} cards)');

      // STAGE 5: Generate First Day's Queue OR Refresh Existing (90-100%)
      _updateProgress(onProgress, 0.9, 'Setting up your study session...');
      print('📋 STAGE 5: Updating flashcard queue...');

      // Check if there's already a queue for today
      final existingSession = await _queueService.getTodaysSession(userId);

      if (existingSession != null && existingSession.totalFlashcards > 0) {
        // Mid-day upload - refresh existing queue with new cards
        print('📋 Queue exists - refreshing with new flashcards...');
        final addedCount = await _queueService.refreshQueueWithNewContent(
          userId: userId,
          courseId: course.id,
          newFlashcardIds: allFlashcards,
          topicTitle: '${course.title} - New Content',
        );
        print('✅ Added $addedCount new flashcards to existing queue');
      } else {
        // First upload of the day - generate fresh queue
        await _queueService.generateTodaysQueue(userId);
        print('✅ First day\'s queue ready');
      }

      _updateProgress(onProgress, 1.0, 'Pipeline complete! Ready to study.');

      // Create result summary
      final result = PipelineResult(
        success: true,
        courseId: course.id,
        courseName: course.title,
        timetableId: timetable['id'] as String,
        examId: exam.id,
        flashcardsGenerated: allFlashcards.length,
        lessonsCreated: totalLessons,
        studyStartDate: DateTime.now(),
        examDate: effectiveExamDate,
        estimatedStudyHours: course.estimatedHours,
      );

      print('🎉 Pipeline completed successfully!');
      print('   - Course: ${result.courseName}');
      print('   - Lessons: ${result.lessonsCreated}');
      print('   - Flashcards: ${result.flashcardsGenerated}');
      print(
          '   - Study Period: ${result.studyStartDate} to ${result.examDate}');
      print('   - Ready to study!');

      // Notify user that content is ready
      try {
        await NotificationService().showLocalNotification(
          title: '📚 Study Plan Ready',
          body:
              'Course "${result.courseName}" with ${result.lessonsCreated} lessons and ${result.flashcardsGenerated} flashcards is ready.',
          data: {
            'type': 'document_pipeline_complete',
            'userId': userId,
            'courseId': result.courseId,
            'timetableId': result.timetableId,
            'examId': result.examId,
          },
        );
      } catch (notifError) {
        print(
            '⚠️ Failed to send pipeline completion notification: $notifError');
      }

      return result;
    } catch (e, stackTrace) {
      print('❌ Pipeline failed: $e');
      print('Stack trace: $stackTrace');

      return PipelineResult(
        success: false,
        error: e.toString(),
        courseId: '',
        courseName: '',
        timetableId: '',
        examId: '',
        flashcardsGenerated: 0,
        lessonsCreated: 0,
        studyStartDate: DateTime.now(),
        examDate: examDate ?? DateTime.now().add(const Duration(days: 30)),
        estimatedStudyHours: 0,
      );
    }
  }

  // ==========================================================================
  // FLASHCARD GENERATION CONFIGURATION
  // ==========================================================================

  /// Number of flashcards to generate per lesson
  /// User preference: 60-70 total cards per day
  /// Assuming 5-6 lessons per day, this gives 60-72 cards daily
  static const int _flashcardsPerLesson = 12;

  // ==========================================================================

  /// Generate flashcards from timetable lesson content
  ///
  /// Creates $_flashcardsPerLesson concept-test flashcards per lesson using Claude AI.
  /// Each flashcard is linked to the lesson and timetable day.
  ///
  /// [userId] - The user's ID
  /// [lesson] - The timetable lesson data
  /// [courseId] - The course ID this lesson belongs to
  ///
  /// Returns list of generated flashcard IDs
  Future<List<String>> _generateFlashcardsForLesson({
    required String userId,
    required Map<String, dynamic> lesson,
    required String courseId,
  }) async {
    try {
      final content = lesson['studyMaterials']?['content'] ?? '';
      if (content.isEmpty) {
        print('⚠️  No content found for lesson: ${lesson['topic']}');
        return [];
      }

      // Use Claude to generate concept-test flashcards
      print(
          '   🤖 Asking Claude to generate $_flashcardsPerLesson flashcards...');

      final flashcardsData = await _claudeService.generateFlashcardsFromContent(
        content: content,
        title: lesson['topic'] ?? 'Lesson',
        count: _flashcardsPerLesson, // Configurable flashcards per lesson
      ); // Save to Firestore with lesson linkage
      final flashcardIds = <String>[];
      for (int i = 0; i < flashcardsData.length; i++) {
        final cardData = flashcardsData[i];
        final cardRef = _firestore.collection('flashcards').doc();

        await cardRef.set({
          'userId': userId,
          'courseId': courseId,
          'lessonId': lesson['id'], // ✅ LINK TO LESSON
          'timetableDay': lesson['day'], // ✅ LINK TO DAY
          'type': 'concept_test',
          'concept': cardData['concept'],
          'conceptNotes': cardData['conceptNotes'],
          'example': cardData['example'],
          'question': cardData['question'],
          'options': cardData['options'],
          'correctAnswer': cardData['correctAnswer'],
          'explanation': cardData['explanation'],
          'subject': lesson['subject'],
          'topic': lesson['topic'],
          'nextReviewDate': Timestamp.fromDate(
            DateTime.parse(lesson['day'] as String),
          ),
          'attempts': 0,
          'correctAttempts': 0,
          'lastResult': null,
          'easeFactor': 2.5, // Starting ease factor for spaced repetition
          'interval': 0, // Days until next review
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        flashcardIds.add(cardRef.id);
        print(
            '   ✅ Flashcard ${i + 1}/$_flashcardsPerLesson created: ${cardData['concept']}');
      }

      return flashcardIds;
    } catch (e) {
      print('❌ Failed to generate flashcards for lesson: $e');
      return [];
    }
  }

  /// Extract topics from course structure for exam creation
  ///
  /// [course] - The course object
  /// Returns list of topic strings
  List<String> _extractTopicsFromCourse(Course course) {
    final topics = <String>[];

    for (final chapter in course.chapters) {
      // Add chapter title as main topic
      topics.add(chapter.title);

      // Add unit titles
      for (final unit in chapter.units) {
        // Add topic titles
        for (final topic in unit.topics) {
          topics.add(topic.title);
        }
      }
    }

    return topics;
  }

  /// Helper to update progress callback
  void _updateProgress(
    Function(double, String)? onProgress,
    double progress,
    String stage,
  ) {
    if (onProgress != null) {
      onProgress(progress, stage);
    }
  }

  /// Format date as YYYY-MM-DD
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

/// Result of the document-to-study pipeline
class PipelineResult {
  final bool success;
  final String? error;
  final String courseId;
  final String courseName;
  final String timetableId;
  final String examId;
  final int flashcardsGenerated;
  final int lessonsCreated;
  final DateTime studyStartDate;
  final DateTime examDate;
  final int estimatedStudyHours;

  PipelineResult({
    required this.success,
    this.error,
    required this.courseId,
    required this.courseName,
    required this.timetableId,
    required this.examId,
    required this.flashcardsGenerated,
    required this.lessonsCreated,
    required this.studyStartDate,
    required this.examDate,
    required this.estimatedStudyHours,
  });

  /// Convert to JSON for storage/display
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'error': error,
      'courseId': courseId,
      'courseName': courseName,
      'timetableId': timetableId,
      'examId': examId,
      'flashcardsGenerated': flashcardsGenerated,
      'lessonsCreated': lessonsCreated,
      'studyStartDate': studyStartDate.toIso8601String(),
      'examDate': examDate.toIso8601String(),
      'estimatedStudyHours': estimatedStudyHours,
    };
  }

  /// Create from JSON
  factory PipelineResult.fromJson(Map<String, dynamic> json) {
    return PipelineResult(
      success: json['success'] as bool,
      error: json['error'] as String?,
      courseId: json['courseId'] as String,
      courseName: json['courseName'] as String,
      timetableId: json['timetableId'] as String,
      examId: json['examId'] as String,
      flashcardsGenerated: json['flashcardsGenerated'] as int,
      lessonsCreated: json['lessonsCreated'] as int,
      studyStartDate: DateTime.parse(json['studyStartDate'] as String),
      examDate: DateTime.parse(json['examDate'] as String),
      estimatedStudyHours: json['estimatedStudyHours'] as int,
    );
  }

  @override
  String toString() {
    if (!success) {
      return 'PipelineResult(success: false, error: $error)';
    }
    return '''
PipelineResult(
  success: true,
  course: $courseName ($courseId),
  timetable: $timetableId,
  exam: $examId,
  flashcards: $flashcardsGenerated,
  lessons: $lessonsCreated,
  study period: ${_formatDate(studyStartDate)} to ${_formatDate(examDate)},
  estimated hours: $estimatedStudyHours
)''';
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
