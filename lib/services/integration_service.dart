import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../services/chatgpt_service_v2.dart';
import 'ai/ai_router.dart';
import '../services/database_service.dart';
import '../services/pdf_processing_service.dart';
import '../services/subscription_service.dart';
import '../services/auth_service.dart';
import '../models/student_profile.dart';
import '../models/course.dart';
import '../models/flashcard_session.dart';
import '../models/exam.dart';
import '../models/failed_question.dart';
import '../services/ai_service.dart';
import '../services/analytics_service.dart';
import 'analytics_events.dart';
import '../models/presence.dart';
import '../services/quest_integration_service.dart';
import '../services/xp_integration_service.dart';
import '../services/document_to_study_pipeline_service.dart';
import '../services/flashcard_recycling_service.dart';
import '../services/lesson_progress_service.dart';
import '../services/adaptive_timetable_service.dart';
import '../services/flashcard_queue_service.dart';
import '../services/ai_timetable_service.dart';
import '../services/timetable_study_service.dart';
import '../services/document_service.dart';
import '../services/chatgpt_service.dart';
import '../services/auto_exam_scheduler_service.dart';
import 'ai/claude_service.dart';
import '../utils/logger.dart';
import 'notifications/notification_service.dart';

/// Integration layer bridging ChatGPT v2 and DatabaseService for UI flows
/// This class intentionally exposes only the methods consumed by UIIntegrationService and providers.
///
/// ✨ PHASE 2 INTEGRATION: Now includes all Phase 2 services for enhanced study flow
class IntegrationService {
  IntegrationService({
    required ChatGPTServiceV2 chatGPTService,
    required DatabaseService databaseService,
    required PDFProcessingService pdfService,
    AIRouter? aiRouter,
    DocumentToStudyPipelineService? pipelineService,
    FlashcardRecyclingService? recyclingService,
    LessonProgressService? progressService,
    AdaptiveTimetableService? adaptiveService,
    FlashcardQueueService? queueService,
    AITimetableService? aiTimetableService,
    TimetableStudyService? timetableStudyService,
    ClaudeService? claudeService,
    ChatGPTService? chatGPTServiceOld,
    AutoExamSchedulerService? autoExamSchedulerService,
  })  : _chatGPTService = chatGPTService,
        _databaseService = databaseService,
        _pdfService = pdfService,
        _aiRouter = aiRouter,
        _claudeService = claudeService ?? ClaudeService() {
    // Initialize Phase 2 services with proper dependencies
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final ClaudeService claude = _claudeService;
    final ChatGPTService chatGPTOld =
        chatGPTServiceOld ?? ChatGPTService(apiKey: '');
    final DocumentService docService =
        DocumentService(chatGPTService: chatGPTOld);
    final AITimetableService aiTimetable = aiTimetableService ??
        AITimetableService(
          claudeService: claude,
          documentService: docService,
          firestore: firestore,
        );
    final TimetableStudyService timetableStudy = timetableStudyService ??
        TimetableStudyService(claudeService: claude, firestore: firestore);

    _pipelineService = pipelineService ??
        DocumentToStudyPipelineService(
          timetable: aiTimetable,
          claudeService: claude,
          firestore: firestore,
        );
    _recyclingService = recyclingService ??
        FlashcardRecyclingService(
          firestore: firestore,
          claudeService: claude,
        );
    _progressService = progressService ??
        LessonProgressService(
          firestore: firestore,
          timetableStudyService: timetableStudy,
        );
    _adaptiveService =
        adaptiveService ?? AdaptiveTimetableService(firestore: firestore);
    _queueService = queueService ?? FlashcardQueueService();
    _autoExamScheduler = autoExamSchedulerService ??
        AutoExamSchedulerService(
          claudeService: claude,
          firestore: firestore,
        );
  }

  final ChatGPTServiceV2 _chatGPTService;
  final DatabaseService _databaseService;
  final PDFProcessingService _pdfService;
  final AIRouter? _aiRouter;
  final ClaudeService _claudeService;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();
  final AIService _aiService = AIService();
  final AnalyticsService _analytics = AnalyticsService();
  final QuestIntegrationService _questIntegration = QuestIntegrationService();
  final XPIntegrationService _xpIntegration = XPIntegrationService();
  final SubscriptionService _subscriptionService = SubscriptionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  // ✨ Phase 2 Services - Enhanced Study Flow
  late final DocumentToStudyPipelineService _pipelineService;
  late final FlashcardRecyclingService _recyclingService;
  late final LessonProgressService _progressService;
  late final AdaptiveTimetableService _adaptiveService;
  late final FlashcardQueueService _queueService;
  late final AutoExamSchedulerService _autoExamScheduler;

  // Onboarding
  Future<Result<StudentProfile>> completeOnboarding({
    required String userId,
    required Map<String, String> answers,
  }) async {
    try {
      final analysis = await _chatGPTService.analyzeOnboardingAnswers(answers);
      if (analysis.isError) return Result.error(analysis.errorMessage!);
      final data = analysis.data!;
      final profile = StudentProfile(
        id: _generateId(),
        userId: userId,
        learningStyle: data['learningStyle'] ?? 'visual',
        learningSpeed: data['learningSpeed'] ?? 'medium',
        studyGoal: data['studyGoal'] ?? 'improve_grades',
        availableHours: Map<String, int>.from(data['availableHours'] ?? {}),
        preferredStudyTime: data['preferredStudyTime'] ?? 'evening',
        sessionDuration: data['sessionDuration'] ?? 25,
        breakDuration: data['breakDuration'] ?? 5,
        weakestSubjects: List<String>.from(data['weakestSubjects'] ?? []),
        strengths: List<String>.from(data['strengths'] ?? []),
        motivationType: data['motivationType'] ?? 'achievement',
        difficultyPreference: data['difficultyPreference'] ?? 'moderate',
        studyHabits: Map<String, bool>.from(data['studyHabits'] ?? {}),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final save = await _databaseService.saveStudentProfile(profile);
      if (save.isError) return Result.error(save.errorMessage!);
      return Result.success(profile);
    } catch (e) {
      _errorHandler.handleError(e, context: 'completeOnboarding');
      return Result.error('Failed to complete onboarding: $e');
    }
  }

  /// Save onboarding answers WITH AI analysis and direct profile mapping
  /// Used by optimized onboarding screen
  /// Sends answers to AI for intelligent analysis AND saves direct mappings
  Future<Result<void>> saveOnboardingAnswers({
    required String userId,
    required Map<String, String> answers,
  }) async {
    try {
      if (userId.trim().isEmpty) {
        print('❌ saveOnboardingAnswers: missing userId');
        return Result.error('No authenticated user. Please sign in again.');
      }
      // Debug logging
      print('🔍 saveOnboardingAnswers called for userId: $userId');
      print('📝 Answers received: $answers');

      // 1. Send answers to AI for intelligent analysis (runs in background)
      // ignore: unawaited_futures
      _chatGPTService.analyzeOnboardingAnswers(answers).then((analysis) {
        if (analysis.isSuccess) {
          final aiData = analysis.data!;
          print('✅ AI analysis completed successfully');
          // Save AI insights to Firestore for future use
          FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('ai_insights')
              .doc('onboarding_analysis')
              .set({
            'analyzed_at': DateTime.now().toIso8601String(),
            'learning_style_ai': aiData['learningStyle'],
            'learning_speed_ai': aiData['learningSpeed'],
            'study_goal_ai': aiData['studyGoal'],
            'weakest_subjects_ai': aiData['weakestSubjects'],
            'strengths_ai': aiData['strengths'],
            'motivation_type_ai': aiData['motivationType'],
            'difficulty_preference_ai': aiData['difficultyPreference'],
            'ai_recommendations': aiData['recommendations'] ?? {},
            'raw_answers': answers,
          }).then((_) {
            print('✅ AI insights saved to Firestore');
          }).catchError((e) {
            print('⚠️ Failed to save AI insights: $e');
          });
        } else {
          print('⚠️ AI analysis failed: ${analysis.errorMessage}');
        }
      }).catchError((e) {
        print('⚠️ AI analysis error: $e');
      });

      // 2. Also create immediate profile from direct mapping (for instant use)
      print('📋 Creating student profile from answers...');
      final profile = StudentProfile(
        id: _generateId(),
        userId: userId,
        learningStyle: answers['learning_style'] ?? 'visual',
        learningSpeed: 'medium', // Default (AI can refine this)
        studyGoal: answers['primary_goal'] ?? 'exams',
        availableHours:
            _parseAvailableTime(answers['available_time'] ?? '5-10'),
        preferredStudyTime: answers['study_time'] ?? 'afternoon',
        sessionDuration:
            _parseFocusDuration(answers['focus_duration'] ?? '30-45'),
        breakDuration: 5, // Default 5 minutes
        weakestSubjects: [answers['primary_subject'] ?? 'math'],
        strengths: [], // To be filled by AI analysis
        motivationType: answers['motivation_type'] ?? 'understanding',
        difficultyPreference: answers['difficulty_preference'] ?? 'easy_first',
        studyHabits: {
          'preferred_method': answers['study_method'] == 'flashcards',
          'daily_reminders': answers['reminder_preference'] == 'daily',
        },
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      print('✅ Student profile created with ID: ${profile.id}');

      // Save student profile
      print('💾 Saving student profile to Firestore...');
      final save = await _databaseService.saveStudentProfile(profile);
      if (save.isError) {
        print('❌ Failed to save student profile: ${save.errorMessage}');
        _errorHandler.handleError(
          save.errorMessage!,
          context: 'saveOnboardingAnswers - saveStudentProfile',
        );
        return Result.error(
            'Failed to save student profile: ${save.errorMessage}');
      }
      print('✅ Student profile saved successfully');

      // 🎁 Start free trial for new user
      print('🎁 Starting free trial for new user...');
      try {
        final isEligible =
            await _subscriptionService.isEligibleForTrial(userId);
        if (isEligible) {
          final trial = await _subscriptionService.startFreeTrial(userId);
          print('✅ Free trial started: ${trial.id}, ends: ${trial.endDate}');
        } else {
          print('ℹ️ User not eligible for trial (already had one)');
        }
      } catch (trialError) {
        print(
            '⚠️ Failed to start trial, but continuing onboarding: $trialError');
        // Don't fail onboarding if trial creation fails
      }

      // Mark onboarding as completed in user document
      print('🎯 Marking onboarding as completed...');
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({'onboardingCompleted': true});
        print('✅ Onboarding marked as completed (update)');
      } catch (e) {
        // If update fails, try setting the field instead (document might not exist)
        print('⚠️ Update failed, trying set with merge: $e');
        _errorHandler.handleError(
          e,
          context: 'saveOnboardingAnswers - update onboardingCompleted',
        );
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .set({'onboardingCompleted': true}, SetOptions(merge: true));
          print('✅ Onboarding marked as completed (set with merge)');
        } catch (setError) {
          print('⚠️ Set with merge also failed: $setError');
          _errorHandler.handleError(
            setError,
            context: 'saveOnboardingAnswers - set onboardingCompleted',
          );
          // Don't fail the whole operation if this fails
        }
      }

      // Log analytics
      print('📊 Logging analytics event...');
      // ignore: unawaited_futures
      _analytics.logEvent(
        eventName: AnalyticsEvents.onboardingComplete,
        parameters: {
          'user_id': userId,
          'learning_style': profile.learningStyle,
          'study_goal': profile.studyGoal,
          'ai_analysis_enabled':
              'true', // Firebase Analytics requires string or number, not boolean
        },
      );

      print('🎉 Onboarding completed successfully!');
      return Result.success(null);
    } catch (e) {
      print('❌ Onboarding failed with exception: $e');
      print('📚 Stack trace: ${StackTrace.current}');
      _errorHandler.handleError(e, context: 'saveOnboardingAnswers');
      return Result.error('Failed to save onboarding answers: $e');
    }
  }

  Map<String, int> _parseAvailableTime(String timeRange) {
    // Convert "5-10" to available hours per week
    final hours = int.tryParse(timeRange.split('-').first) ?? 5;
    return {
      'monday': hours ~/ 7,
      'tuesday': hours ~/ 7,
      'wednesday': hours ~/ 7,
      'thursday': hours ~/ 7,
      'friday': hours ~/ 7,
      'saturday': hours ~/ 7,
      'sunday': hours ~/ 7,
    };
  }

  int _parseFocusDuration(String duration) {
    // Convert "30-45" to session duration in minutes
    final minutes = int.tryParse(duration.split('-').first) ?? 30;
    return minutes;
  }

  // Presence wrappers for exam editor
  Stream<List<PresenceParticipant>> streamExamPresence(String examId) {
    return _databaseService.streamExamPresence(examId);
  }

  Future<Result<void>> joinExamPresence({
    required String examId,
    required PresenceParticipant participant,
  }) async {
    final res = await _databaseService.setExamPresence(
      examId: examId,
      participant: participant,
    );
    // ignore: unawaited_futures
    _analytics.logEvent(eventName: AnalyticsEvents.presenceJoin, parameters: {
      'exam_id': examId,
      'user_id': participant.userId,
    });
    return res;
  }

  Future<Result<void>> heartbeatExamPresence({
    required String examId,
    required String userId,
  }) async {
    return _databaseService.updateExamPresenceHeartbeat(
        examId: examId, userId: userId);
  }

  Future<Result<void>> leaveExamPresence({
    required String examId,
    required String userId,
  }) async {
    final res = await _databaseService.removeExamPresence(
        examId: examId, userId: userId);
    // ignore: unawaited_futures
    _analytics.logEvent(eventName: AnalyticsEvents.presenceLeave, parameters: {
      'exam_id': examId,
      'user_id': userId,
    });
    return res;
  }

  // Exams: Generate questions with AI and append to exam
  Future<Result<int>> generateExamQuestions({
    required String examId,
    required String sourceText,
    required int count,
    required String difficulty,
    required String subject,
  }) async {
    try {
      if (sourceText.trim().isEmpty) {
        return Result.error('Source text cannot be empty');
      }
      if (count <= 0 || count > 50) {
        return Result.error('Count must be between 1 and 50');
      }

      final aiQuestions = await _aiService.generateQuestions(
        text: sourceText,
        count: count,
        difficulty: difficulty,
        subject: subject,
      );

      if (aiQuestions.isEmpty) {
        return Result.error('AI did not return any questions');
      }

      final mapped = aiQuestions
          .map((q) => ExamQuestion(
                id: (q['id'] as String?) ?? '',
                type: 'multiple_choice',
                question: (q['question'] as String?) ?? '',
                options: List<String>.from(q['options'] ?? const <String>[]),
                correctAnswer: (q['correctAnswer'] as String?) ?? '',
                points: 1,
                difficulty: (q['difficulty'] as String?) ?? difficulty,
                topic: subject,
                explanation: (q['explanation'] as String?) ?? '',
                hints: q['hint'] != null
                    ? <String>[q['hint'] as String]
                    : const <String>[],
              ))
          .toList();

      final save = await _databaseService.addQuestionsToExam(examId, mapped);
      if (save.isError) return Result.error(save.errorMessage!);

      // Fire analytics (best-effort)
      // ignore: unawaited_futures
      _analytics.logEvent(
        eventName: AnalyticsEvents.examQuestionGenerated,
        parameters: {
          'exam_id': examId,
          'count': mapped.length,
          'difficulty': difficulty,
          'subject': subject,
        },
      );

      return Result.success(mapped.length);
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateExamQuestions');
      return Result.error('Failed to generate questions: $e');
    }
  }

  // Document processing
  Future<Result<Course>> processDocument({
    required String userId,
    required String filePath,
    required String fileName,
  }) async {
    try {
      final text = await _pdfService.extractTextFromPDF(File(filePath));
      if (text.isError) return Result.error(text.errorMessage!);
      final analysis = await _chatGPTService.analyzeDocument(
        extractedText: text.data!,
        fileName: fileName,
      );
      if (analysis.isError) return Result.error(analysis.errorMessage!);
      final data = analysis.data!;
      final course = Course(
        id: _generateId(),
        userId: userId,
        title: data['title'] ?? 'Untitled Course',
        description: data['description'] ?? '',
        estimatedHours: data['estimatedHours'] ?? 0,
        difficulty: data['difficulty'] ?? 'beginner',
        chapters: (data['chapters'] as List<dynamic>?)
                ?.map((c) => Chapter.fromMap(c as Map<String, dynamic>))
                .toList() ??
            [],
        learningObjectives: List<String>.from(data['learningObjectives'] ?? []),
        prerequisites: List<String>.from(data['prerequisites'] ?? []),
        sourceFile: fileName,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final save = await _databaseService.saveCourse(course);
      if (save.isError) return Result.error(save.errorMessage!);
      return Result.success(course);
    } catch (e) {
      _errorHandler.handleError(e, context: 'processDocument');
      return Result.error('Failed to process document: $e');
    }
  }

  // Flashcards
  Future<Result<FlashcardSession>> startFlashcardSession({
    required String userId,
    required String subject,
    required String topic,
    required String sourceMaterial,
  }) async {
    try {
      final profileRes = await _databaseService.getStudentProfile(userId);
      if (profileRes.isError) return Result.error(profileRes.errorMessage!);
      final profile = profileRes.data;
      if (profile == null) return Result.error('Student profile not found');

      final sessionsRes =
          await _databaseService.getFlashcardSessionsByUser(userId);
      if (sessionsRes.isError) return Result.error(sessionsRes.errorMessage!);
      final sessions = sessionsRes.data!;
      final performanceHistory = _buildPerformanceHistory(sessions);

      final failedRes = await _databaseService.getFailedQuestionsByUser(userId);
      if (failedRes.isError) return Result.error(failedRes.errorMessage!);
      final pendingReviews = _buildPendingReviews(failedRes.data!);

      final aiRes = await _chatGPTService.generateDailyFlashcards(
        subject: subject,
        topic: topic,
        sourceMaterial: sourceMaterial,
        studentProfile: profile.toFirestore(),
        performanceHistory: performanceHistory,
        pendingReviews: pendingReviews,
      );
      if (aiRes.isError) return Result.error(aiRes.errorMessage!);
      final data = aiRes.data!;
      final session = FlashcardSession(
        id: data['sessionId'] ?? _generateId(),
        userId: userId,
        subject: subject,
        topic: topic,
        flashcards: (data['flashcards'] as List<dynamic>?)
                ?.map((f) => Flashcard.fromMap(f as Map<String, dynamic>))
                .toList() ??
            [],
        reviewCards: (data['reviewCards'] as List<dynamic>?)
                ?.map((f) => Flashcard.fromMap(f as Map<String, dynamic>))
                .toList() ??
            [],
        startTime: DateTime.now(),
        totalCards: (data['flashcards'] as List<dynamic>?)?.length ?? 0,
        correctAnswers: 0,
        incorrectAnswers: 0,
        accuracy: 0.0,
        timeSpent: 0,
        performanceData: {},
        sessionGoals: List<String>.from(data['sessionGoals'] ?? []),
        successCriteria:
            Map<String, dynamic>.from(data['successCriteria'] ?? {}),
        status: 'active',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final save = await _databaseService.saveFlashcardSession(session);
      if (save.isError) return Result.error(save.errorMessage!);
      return Result.success(session);
    } catch (e) {
      _errorHandler.handleError(e, context: 'startFlashcardSession');
      return Result.error('Failed to start flashcard session: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> completeFlashcardSession({
    required String sessionId,
    required List<Map<String, dynamic>> answers,
  }) async {
    try {
      final sessionRes =
          await _databaseService.getFlashcardSessionById(sessionId);
      if (sessionRes.isError) return Result.error(sessionRes.errorMessage!);
      final session = sessionRes.data;
      if (session == null) return Result.error('Flashcard session not found');

      final perf = _calculateSessionPerformance(session, answers);
      final updated = session.copyWith(
        endTime: DateTime.now(),
        correctAnswers: perf['correctAnswers'],
        incorrectAnswers: perf['incorrectAnswers'],
        accuracy: perf['accuracy'],
        timeSpent: perf['timeSpent'],
        performanceData: perf['performanceData'],
        status: 'completed',
        updatedAt: DateTime.now(),
      );
      final save = await _databaseService.saveFlashcardSession(updated);
      if (save.isError) return Result.error(save.errorMessage!);

      final analysis = await _chatGPTService.analyzePerformanceAndRecommend(
        sessionData: updated.toFirestore(),
        studentProfile: await _getStudentProfileMap(updated.userId),
      );
      if (analysis.isError) return Result.error(analysis.errorMessage!);

      await _saveFailedQuestions(updated, answers, analysis.data!);
      return Result.success({
        'session': updated,
        'analysis': analysis.data!,
        'performance': perf
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'completeFlashcardSession');
      return Result.error('Failed to complete flashcard session: $e');
    }
  }

  // Exams
  Future<Result<Exam>> startExam({
    required String userId,
    required String subject,
    required List<Map<String, dynamic>> topicsCovered,
  }) async {
    try {
      final sessionsRes =
          await _databaseService.getFlashcardSessionsByUser(userId);
      if (sessionsRes.isError) return Result.error(sessionsRes.errorMessage!);
      final performance = _buildPerformanceHistory(sessionsRes.data!);
      final failedRes = await _databaseService.getFailedQuestionsByUser(userId);
      if (failedRes.isError) return Result.error(failedRes.errorMessage!);

      final ai = await _chatGPTService.generateWeeklyExam(
        topicsCovered: topicsCovered,
        performanceData: performance,
        failedQuestions: failedRes.data!.map((f) => f.toFirestore()).toList(),
        subject: subject,
      );
      if (ai.isError) return Result.error(ai.errorMessage!);
      final data = ai.data!;
      final exam = Exam(
        id: data['examId'] ?? _generateId(),
        userId: userId,
        title: data['title'] ?? 'Weekly Exam',
        subject: subject,
        totalPoints: data['totalPoints'] ?? 100,
        timeLimit: data['timeLimit'] ?? 60,
        questions: (data['questions'] as List<dynamic>?)
                ?.map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
                .toList() ??
            [],
        topics: List<String>.from(data['topics'] ?? []),
        difficultyDistribution:
            Map<String, int>.from(data['difficultyDistribution'] ?? {}),
        instructions: data['instructions'] ?? '',
        passingScore: data['passingScore'] ?? 70,
        status: 'active',
        startTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final save = await _databaseService.saveExam(exam);
      if (save.isError) return Result.error(save.errorMessage!);
      return Result.success(exam);
    } catch (e) {
      _errorHandler.handleError(e, context: 'startExam');
      return Result.error('Failed to start exam: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> completeExam({
    required String examId,
    required List<Map<String, dynamic>> studentAnswers,
    String? timetableId,
    int? studyTimeMinutes,
  }) async {
    try {
      final examRes = await _databaseService.getExamById(examId);
      if (examRes.isError) return Result.error(examRes.errorMessage!);
      final exam = examRes.data;
      if (exam == null) return Result.error('Exam not found');

      // Analyze exam results with AI
      final ai = await _chatGPTService.analyzeExamResults(
        examData: exam.toFirestore(),
        studentAnswers: studentAnswers,
        studentId: exam.userId,
      );
      if (ai.isError) return Result.error(ai.errorMessage!);
      final analysis = ai.data!;

      final percentage = (analysis['percentage'] as num?)?.toDouble() ?? 0.0;
      final score = (analysis['score'] as num?)?.toInt() ?? 0;

      final updated = exam.copyWith(
        endTime: DateTime.now(),
        timeSpent: analysis['timeSpent'],
        score: score,
        percentage: percentage,
        passed: analysis['passed'],
        analysis: analysis,
        status: 'graded',
        updatedAt: DateTime.now(),
      );

      final save = await _databaseService.saveExam(updated);
      if (save.isError) return Result.error(save.errorMessage!);

      // Save failed questions for review
      await _saveFailedQuestionsFromExam(updated, analysis);

      // ============================================================================
      // PHASE 2 INTEGRATION: Adaptive Learning Services
      // ============================================================================

      try {
        // 1. FLASHCARD QUEUE SERVICE: Track failed questions for future queue generation
        // Note: Queue service generates daily queues automatically including failed questions
        // through spaced repetition - no need to manually add them
        final failedQuestions =
            analysis['failedQuestions'] as List<dynamic>? ?? [];
        final partiallyCorrectQuestions =
            analysis['partiallyCorrectQuestions'] as List<dynamic>? ?? [];

        if (failedQuestions.isNotEmpty ||
            partiallyCorrectQuestions.isNotEmpty) {
          Logger.info(
              '📚 Identified ${failedQuestions.length + partiallyCorrectQuestions.length} questions for review (will appear in future queue)');
        }

        // 2. ADAPTIVE TIMETABLE SERVICE: Adjust schedule if poor performance
        if (percentage < 70.0 && timetableId != null) {
          Logger.info(
              '📉 Low score detected ($percentage%), adapting timetable...');

          final adaptationResult = await adaptiveService.adaptTimetable(
            userId: exam.userId,
            timetableId: timetableId,
            applyChanges: true,
          );

          Logger.info(
              '📅 Timetable adapted: ${adaptationResult.adjustmentsMade.length} adjustments made');

          // Add to analysis
          analysis['timetableAdapted'] = true;
          analysis['adaptationDetails'] = {
            'totalTopicsAnalyzed': adaptationResult.totalTopicsAnalyzed,
            'adjustmentsMade': adaptationResult.adjustmentsMade.length,
            'timeReduced': adaptationResult.totalTimeReduced.inMinutes,
            'timeAdded': adaptationResult.totalTimeAdded.inMinutes,
            'strugglingTopics': adaptationResult.strugglingTopics,
          };
        }

        // 3. LESSON PROGRESS SERVICE: Mark exam as completed lesson
        if (timetableId != null && studyTimeMinutes != null) {
          final lessonResult = await progressService.completeLesson(
            userId: exam.userId,
            lessonId: examId,
            timetableId: timetableId,
            studyTimeMinutes: studyTimeMinutes,
          );

          Logger.info(
              '✅ Exam recorded as completed lesson: Score ${lessonResult.comprehensionScore}/5.0');

          analysis['lessonTracking'] = {
            'comprehensionScore': lessonResult.comprehensionScore,
            'flashcardAccuracy': lessonResult.flashcardAccuracy,
            'studyTimeMinutes': lessonResult.studyTimeMinutes,
          };

          // 3.5 AUTO EXAM GENERATION: Check if milestone reached to generate next exam
          final courseId = exam.subject; // courseId stored in subject field
          if (courseId.isNotEmpty) {
            checkAndGenerateExamsForMilestone(
              userId: exam.userId,
              courseId: courseId,
              lessonId: examId,
            ).catchError((e) {
              Logger.warning(
                  '⚠️ Failed to auto-generate exams for milestone: $e');
            });
          }
        }

        // 4. DOCUMENT PIPELINE SERVICE: Extract weak topics for study material generation
        final weakTopics = analysis['weakTopics'] as List<dynamic>? ?? [];
        if (weakTopics.isNotEmpty) {
          Logger.info(
              '📝 Identified ${weakTopics.length} weak topics for additional study');

          analysis['studyRecommendations'] = weakTopics.map((topic) {
            return {
              'topic': topic,
              'recommendation': 'Review and practice this topic',
              'priority': 'high',
            };
          }).toList();
        }
      } catch (e, stackTrace) {
        // Log integration errors but don't fail the exam completion
        Logger.error('⚠️ Error in Phase 2 integration: $e\n$stackTrace');
        analysis['integrationErrors'] = e.toString();
      }

      return Result.success({
        'exam': updated.toMap(),
        'analysis': analysis,
      });
    } catch (e, stackTrace) {
      _errorHandler.handleError(e, context: 'completeExam');
      Logger.error('❌ Error completing exam: $e\n$stackTrace');
      return Result.error('Failed to complete exam: $e');
    }
  }

  // Exams - provider support
  Future<Result<List<Map<String, dynamic>>>> getUpcomingExams({
    String? userId,
    int limit = 50,
  }) async {
    try {
      final uid = userId ?? _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      final now = DateTime.now();
      final querySnapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: ['draft', 'active', 'scheduled'])
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final exams = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      // Filter exams that are scheduled in the future or active
      final upcomingExams = exams.where((exam) {
        final startTime = exam['startTime'];
        if (startTime == null) return true; // Include if no start time set
        if (startTime is Timestamp) {
          return startTime
              .toDate()
              .isAfter(now.subtract(const Duration(hours: 1)));
        }
        return true;
      }).toList();

      return Result.success(upcomingExams);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getUpcomingExams');
      return Result.error('Failed to get upcoming exams: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getExamHistory({
    String? userId,
    int limit = 100,
  }) async {
    try {
      final uid = userId ?? _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      // Query exam submissions collection for completed exams
      final submissionsSnapshot = await _firestore
          .collection('exam_submissions')
          .where('userId', isEqualTo: uid)
          .orderBy('submittedAt', descending: true)
          .limit(limit)
          .get();

      final submissions = submissionsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      // Also get completed exams from main exams collection
      final completedExamsSnapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: ['completed', 'graded'])
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .get();

      final completedExams = completedExamsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      // Merge and deduplicate
      final Map<String, Map<String, dynamic>> mergedMap = {};
      for (final exam in completedExams) {
        mergedMap[exam['id'] as String] = exam;
      }
      for (final submission in submissions) {
        final examId = submission['examId'] as String?;
        if (examId != null && !mergedMap.containsKey(examId)) {
          mergedMap[examId] = submission;
        }
      }

      final history = mergedMap.values.toList()
        ..sort((a, b) {
          final aTime = a['submittedAt'] ?? a['updatedAt'] ?? a['endTime'];
          final bTime = b['submittedAt'] ?? b['updatedAt'] ?? b['endTime'];
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          final aDate = aTime is Timestamp
              ? aTime.toDate()
              : DateTime.parse(aTime.toString());
          final bDate = bTime is Timestamp
              ? bTime.toDate()
              : DateTime.parse(bTime.toString());
          return bDate.compareTo(aDate); // Descending order
        });

      return Result.success(history);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getExamHistory');
      return Result.error('Failed to get exam history: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> getExamById(String examId) async {
    try {
      final res = await _databaseService.getExamById(examId);
      if (res.isError) return Result.error(res.errorMessage!);
      final exam = res.data;
      if (exam == null) return Result.error('Exam not found');
      return Result.success(exam.toMap());
    } catch (e) {
      _errorHandler.handleError(e, context: 'getExamById');
      return Result.error('Failed to get exam: $e');
    }
  }

  /// Stream a single exam for real-time editing
  Stream<Exam?> streamExamById(String examId) {
    return _databaseService.streamExamById(examId);
  }

  /// Update exam fields (partial)
  Future<Result<void>> updateExamFields(
      String examId, Map<String, dynamic> updates) async {
    try {
      return await _databaseService.updateExamFields(examId, updates);
    } catch (e) {
      _errorHandler.handleError(e, context: 'updateExamFields');
      return Result.error('Failed to update exam: $e');
    }
  }

  /// Add question to exam
  Future<Result<void>> addQuestionToExam(
      String examId, ExamQuestion question) async {
    try {
      return await _databaseService.addQuestionToExam(examId, question);
    } catch (e) {
      _errorHandler.handleError(e, context: 'addQuestionToExam');
      return Result.error('Failed to add question: $e');
    }
  }

  /// Update a question in an exam
  Future<Result<void>> updateQuestionInExam(
      String examId, ExamQuestion question) async {
    try {
      return await _databaseService.updateQuestionInExam(examId, question);
    } catch (e) {
      _errorHandler.handleError(e, context: 'updateQuestionInExam');
      return Result.error('Failed to update question: $e');
    }
  }

  /// Delete a question from an exam
  Future<Result<void>> deleteQuestionFromExam(
      String examId, String questionId) async {
    try {
      return await _databaseService.deleteQuestionFromExam(examId, questionId);
    } catch (e) {
      _errorHandler.handleError(e, context: 'deleteQuestionFromExam');
      return Result.error('Failed to delete question: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> submitExamAnswers({
    required String examId,
    required Map<String, dynamic> answers,
  }) async {
    try {
      // Analyze and complete the exam using existing completeExam API
      final studentAnswers = List<Map<String, dynamic>>.from(
          answers['answers'] as List<dynamic>? ?? <dynamic>[]);
      final result = await completeExam(
        examId: examId,
        studentAnswers: studentAnswers,
      );
      if (result.isError) return Result.error(result.errorMessage!);
      return Result.success(result.data ?? <String, dynamic>{});
    } catch (e) {
      _errorHandler.handleError(e, context: 'submitExamAnswers');
      return Result.error('Failed to submit exam answers: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> generateWeeklyExam() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      // Step 1: Get topics covered from study sessions
      final topicsCovered = await _getTopicsCoveredFromStudyHistory(uid);

      if (topicsCovered.isEmpty) {
        return Result.error(
            'No study history found. Please complete some study sessions or flashcards first.');
      }

      // Step 2: Get performance data from analytics
      final performanceData = await _getUserPerformanceData(uid);

      // Step 3: Get failed questions from review system
      final failedQuestions = await _getFailedQuestions(uid);

      // Step 4: Determine primary subject from covered topics
      final subject = _determinePrimarySubject(topicsCovered);

      // Step 5: Build comprehensive text from topics for Claude
      final topicsText = _buildTopicsTextForExam(
        topicsCovered: topicsCovered,
        performanceData: performanceData,
        failedQuestions: failedQuestions,
      );

      // Step 6: Determine difficulty based on performance
      final difficulty = _determineExamDifficulty(performanceData);

      // Step 7: Generate exam questions using AI with multi-backend fallback
      final questionCount = 20; // Standard weekly exam size
      var questions = <Map<String, dynamic>>[];
      var generatedBy = 'unknown';

      // Try Claude first (primary for course content)
      try {
        questions = await _claudeService.generateQuestions(
          text: topicsText,
          count: questionCount,
          difficulty: difficulty,
          subject: subject,
        );
        if (questions.isNotEmpty) {
          generatedBy = 'claude';
          Logger.info('📝 Exam questions generated by Claude');
        }
      } catch (claudeError) {
        Logger.warning('⚠️ Claude question generation failed: $claudeError');
      }

      // Fallback 1: Try ChatGPT via AIRouter if Claude fails
      if (questions.isEmpty && _aiRouter != null) {
        try {
          final aiResult = await _aiRouter!.chat({
            'task': 'exam_generation',
            'messages': [
              {
                'role': 'system',
                'content': 'You are an exam question generator. Generate multiple choice questions based on the provided study material. Return ONLY valid JSON array of questions.'
              },
              {
                'role': 'user',
                'content': '''Generate $questionCount $difficulty difficulty multiple choice questions for $subject based on:

$topicsText

Return JSON array format:
[{"id": "q1", "question": "...", "options": ["A", "B", "C", "D"], "correctAnswer": "A", "explanation": "...", "difficulty": "$difficulty", "topic": "..."}]'''
              }
            ],
            'temperature': 0.7,
            'max_tokens': 4000,
          });

          if (aiResult.isSuccess && aiResult.data != null) {
            final content = aiResult.data!['choices']?[0]?['message']?['content']?.toString() ?? '';
            final parsed = _parseQuestionsJson(content);
            if (parsed != null && parsed.isNotEmpty) {
              questions = parsed;
              generatedBy = 'openai_fallback';
              Logger.info('📝 Exam questions generated by OpenAI fallback');
            }
          }
        } catch (openaiError) {
          Logger.warning('⚠️ OpenAI fallback failed: $openaiError');
        }
      }

      // Fallback 2: Generate template-based questions from topics (offline fallback)
      if (questions.isEmpty) {
        Logger.warning('⚠️ All AI providers failed, using template fallback');
        questions = _generateFallbackExamQuestions(
          topicsCovered: topicsCovered,
          subject: subject,
          difficulty: difficulty,
          count: questionCount,
        );
        generatedBy = 'template_fallback';
        Logger.info('📝 Exam questions generated by template fallback (${questions.length} questions)');
      }
      
      // Log generation source for analytics
      Logger.debug('Final exam source: $generatedBy');

      if (questions.isEmpty) {
        return Result.error('Failed to generate exam questions - all providers unavailable');
      }

      // Step 8: Build exam structure
      final examId = 'exam_${DateTime.now().millisecondsSinceEpoch}';
      final examData = _buildExamStructure(
        examId: examId,
        subject: subject,
        questions: questions,
        topicsCovered: topicsCovered,
        difficulty: difficulty,
      );

      // Step 9: Save generated exam to Firestore
      final examRef = _firestore.collection('exams').doc();
      await examRef.set({
        ...examData,
        'id': examRef.id,
        'userId': uid,
        'isAutoGenerated': true,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Step 10: Send notification about the generated exam
      try {
        final title = examData['title'] as String? ?? 'Weekly Exam';
        await NotificationService.sendNotification(
          userId: uid,
          title: '📝 Weekly Exam Ready',
          body:
              'Your weekly exam "$title" has been generated based on this week\'s study.',
          type: NotificationType.quizAvailable,
          data: {
            'examId': examRef.id,
            'type': 'weekly_exam_generated',
          },
        );
        Logger.info('📬 Weekly exam notification sent to user $uid');
      } catch (notifError) {
        Logger.warning(
            '⚠️ Failed to send weekly exam notification: $notifError');
      }

      return Result.success({
        ...examData,
        'id': examRef.id,
        'userId': uid,
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateWeeklyExam');
      return Result.error('Failed to generate weekly exam: $e');
    }
  }

  /// Build comprehensive text from topics for Claude exam generation
  String _buildTopicsTextForExam({
    required List<Map<String, dynamic>> topicsCovered,
    required Map<String, dynamic> performanceData,
    required List<Map<String, dynamic>> failedQuestions,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('=== TOPICS COVERED THIS WEEK ===');
    for (final topic in topicsCovered) {
      final name = topic['name'] ?? topic['topic'] ?? 'Unknown Topic';
      final content = topic['content'] ?? topic['description'] ?? '';
      final keyPoints = topic['keyPoints'] ?? topic['key_points'] ?? [];

      buffer.writeln('\n--- $name ---');
      if (content.toString().isNotEmpty) {
        buffer.writeln(content);
      }
      if (keyPoints is List && keyPoints.isNotEmpty) {
        buffer.writeln('Key Points:');
        for (final point in keyPoints) {
          buffer.writeln('• $point');
        }
      }
    }

    // Include failed questions for remediation focus
    if (failedQuestions.isNotEmpty) {
      buffer.writeln('\n=== AREAS NEEDING REVIEW (Previously Missed) ===');
      for (final fq in failedQuestions) {
        final question = fq['question'] ?? fq['questionText'] ?? '';
        final topic = fq['topic'] ?? '';
        if (question.toString().isNotEmpty) {
          buffer.writeln('• Topic: $topic - Question: $question');
        }
      }
    }

    return buffer.toString();
  }

  /// Determine exam difficulty based on user performance
  String _determineExamDifficulty(Map<String, dynamic> performanceData) {
    final avgScore = performanceData['averageScore'] as num? ?? 70;
    final masteryLevel = performanceData['masteryLevel'] as String? ?? 'medium';

    if (avgScore >= 85 || masteryLevel == 'advanced') {
      return 'hard';
    } else if (avgScore >= 60 || masteryLevel == 'intermediate') {
      return 'medium';
    } else {
      return 'easy';
    }
  }

  /// Parse questions JSON from AI response
  List<Map<String, dynamic>>? _parseQuestionsJson(String content) {
    try {
      final jsonStart = content.indexOf('[');
      final jsonEnd = content.lastIndexOf(']') + 1;
      if (jsonStart != -1 && jsonEnd > jsonStart) {
        final jsonString = content.substring(jsonStart, jsonEnd);
        final List<dynamic> parsed = json.decode(jsonString);
        return parsed.map((q) => Map<String, dynamic>.from(q as Map)).toList();
      }
    } catch (e) {
      Logger.error('Error parsing questions JSON: $e');
    }
    return null;
  }

  /// Generate fallback exam questions when AI is unavailable
  /// Uses template-based question generation from topic metadata
  List<Map<String, dynamic>> _generateFallbackExamQuestions({
    required List<Map<String, dynamic>> topicsCovered,
    required String subject,
    required String difficulty,
    required int count,
  }) {
    final questions = <Map<String, dynamic>>[];
    final questionTypes = [
      'definition',
      'concept',
      'application',
      'comparison',
      'process'
    ];

    for (int i = 0; i < count && i < topicsCovered.length * 4; i++) {
      final topic = topicsCovered[i % topicsCovered.length];
      final topicName = topic['name'] ?? topic['topic'] ?? 'Topic ${i + 1}';
      final keyPoints = topic['keyPoints'] ?? topic['key_points'] ?? [];
      final questionType = questionTypes[i % questionTypes.length];

      // Generate question based on type
      String questionText;
      List<String> options;
      String correctAnswer;
      String explanation;

      switch (questionType) {
        case 'definition':
          questionText = 'What is the definition of $topicName in $subject?';
          options = [
            'The correct definition of $topicName',
            'An incorrect but plausible definition',
            'A related but different concept',
            'None of the above',
          ];
          correctAnswer = 'The correct definition of $topicName';
          explanation = 'Review the materials on $topicName to understand this concept.';
          break;

        case 'concept':
          questionText = 'Which of the following best describes $topicName?';
          options = [
            'The accurate description',
            'A partial description',
            'An outdated concept',
            'A common misconception',
          ];
          correctAnswer = 'The accurate description';
          explanation = 'This tests understanding of $topicName fundamentals.';
          break;

        case 'application':
          questionText = 'How would you apply $topicName in practice?';
          options = [
            'Correct application method',
            'Related but incorrect method',
            'Opposite approach',
            'Unrelated process',
          ];
          correctAnswer = 'Correct application method';
          explanation = 'Understanding application helps reinforce $topicName concepts.';
          break;

        case 'comparison':
          questionText = 'What distinguishes $topicName from related concepts?';
          options = [
            'Key distinguishing characteristic',
            'A similarity, not difference',
            'An unrelated characteristic',
            'Historical context only',
          ];
          correctAnswer = 'Key distinguishing characteristic';
          explanation = 'Compare and contrast helps deepen understanding of $topicName.';
          break;

        case 'process':
        default:
          final keyPoint = keyPoints.isNotEmpty ? keyPoints.first : topicName;
          questionText = 'What is the correct sequence for $keyPoint?';
          options = [
            'Correct sequence',
            'Reversed sequence',
            'Missing key step',
            'Incorrect order',
          ];
          correctAnswer = 'Correct sequence';
          explanation = 'Review the process steps for $topicName carefully.';
          break;
      }

      questions.add({
        'id': 'fallback_q${i + 1}',
        'question': questionText,
        'options': options,
        'correctAnswer': correctAnswer,
        'explanation': explanation,
        'difficulty': difficulty,
        'topic': topicName,
        'type': 'multiple_choice',
        'isFallback': true,
      });
    }

    return questions;
  }

  /// Build exam structure from generated questions
  Map<String, dynamic> _buildExamStructure({
    required String examId,
    required String subject,
    required List<Map<String, dynamic>> questions,
    required List<Map<String, dynamic>> topicsCovered,
    required String difficulty,
  }) {
    // Calculate points per question
    const totalPoints = 100;
    final pointsPerQuestion = totalPoints ~/ questions.length;

    // Add points to each question
    final questionsWithPoints = questions.asMap().entries.map((entry) {
      final idx = entry.key;
      final q = Map<String, dynamic>.from(entry.value);
      q['id'] = q['id'] ?? 'q${idx + 1}';
      q['points'] = pointsPerQuestion;
      return q;
    }).toList();

    // Extract unique topics
    final topics = topicsCovered
        .map((t) => t['name'] ?? t['topic'] ?? 'General')
        .toSet()
        .toList();

    // Calculate difficulty distribution
    final difficultyDist = <String, int>{'easy': 0, 'medium': 0, 'hard': 0};
    for (final q in questionsWithPoints) {
      final d = (q['difficulty'] as String?) ?? 'medium';
      difficultyDist[d] = (difficultyDist[d] ?? 0) + 1;
    }

    return {
      'examId': examId,
      'title': 'Weekly Exam - $subject',
      'subject': subject,
      'totalPoints': totalPoints,
      'timeLimit': 60, // 60 minutes
      'questions': questionsWithPoints,
      'topics': topics,
      'difficultyDistribution': difficultyDist,
      'instructions':
          'Read each question carefully and select the best answer. You have 60 minutes to complete this exam.',
      'passingScore': 70,
      'generatedBy': 'claude', // Track which AI generated this
    };
  }

  /// Get topics covered from user's study history
  Future<List<Map<String, dynamic>>> _getTopicsCoveredFromStudyHistory(
      String userId) async {
    try {
      final now = DateTime.now();
      final oneWeekAgo = now.subtract(const Duration(days: 7));

      // Get flashcard sessions
      final flashcardSessions = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .where('completedAt', isGreaterThan: oneWeekAgo.toIso8601String())
          .get();

      // Get study sessions
      final studySessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('endTime', isGreaterThan: oneWeekAgo.toIso8601String())
          .get();

      final topicsCovered = <Map<String, dynamic>>[];
      final seenTopics = <String>{};

      // Extract topics from flashcard sessions
      for (final doc in flashcardSessions.docs) {
        final data = doc.data();
        final topic = data['topic'] as String?;
        final subject = data['subject'] as String?;
        if (topic != null && !seenTopics.contains(topic)) {
          seenTopics.add(topic);
          topicsCovered.add({
            'topic': topic,
            'subject': subject ?? 'General',
            'source': 'flashcard',
            'completedAt': data['completedAt'],
          });
        }
      }

      // Extract topics from study sessions
      for (final doc in studySessions.docs) {
        final data = doc.data();
        final topics = (data['topicsCovered'] as List<dynamic>?) ?? [];
        final subject = data['subject'] as String?;
        for (final topic in topics) {
          final topicStr = topic.toString();
          if (!seenTopics.contains(topicStr)) {
            seenTopics.add(topicStr);
            topicsCovered.add({
              'topic': topicStr,
              'subject': subject ?? 'General',
              'source': 'study_session',
              'completedAt': data['endTime'],
            });
          }
        }
      }

      return topicsCovered;
    } catch (e) {
      Logger.error('Error getting topics covered: $e');
      return [];
    }
  }

  /// Get user's performance data
  Future<Map<String, dynamic>> _getUserPerformanceData(String userId) async {
    try {
      // Get recent exam results
      final examResults = await _firestore
          .collection('exam_results')
          .where('userId', isEqualTo: userId)
          .orderBy('completedAt', descending: true)
          .limit(10)
          .get();

      double avgScore = 0;
      int totalExams = examResults.docs.length;

      if (totalExams > 0) {
        final scores = examResults.docs
            .map((doc) => (doc.data()['score'] as num?)?.toDouble() ?? 0.0)
            .toList();
        avgScore = scores.reduce((a, b) => a + b) / totalExams;
      }

      return {
        'averageScore': avgScore,
        'totalExamsTaken': totalExams,
        'recentScores':
            examResults.docs.map((doc) => doc.data()['score'] ?? 0).toList(),
      };
    } catch (e) {
      Logger.error('Error getting performance data: $e');
      return {
        'averageScore': 0,
        'totalExamsTaken': 0,
        'recentScores': [],
      };
    }
  }

  /// Get failed questions for targeted practice
  Future<List<Map<String, dynamic>>> _getFailedQuestions(String userId) async {
    try {
      final failedQuestionsSnapshot = await _firestore
          .collection('failed_questions')
          .where('userId', isEqualTo: userId)
          .where('resolved', isEqualTo: false)
          .limit(20)
          .get();

      return failedQuestionsSnapshot.docs
          .map((doc) => {
                ...doc.data(),
                'id': doc.id,
              })
          .toList();
    } catch (e) {
      Logger.error('Error getting failed questions: $e');
      return [];
    }
  }

  /// Determine primary subject from covered topics
  String _determinePrimarySubject(List<Map<String, dynamic>> topicsCovered) {
    if (topicsCovered.isEmpty) return 'General Studies';

    // Count topics by subject
    final subjectCounts = <String, int>{};
    for (final topic in topicsCovered) {
      final subject = topic['subject'] as String? ?? 'General';
      subjectCounts[subject] = (subjectCounts[subject] ?? 0) + 1;
    }

    // Return subject with most topics
    return subjectCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  // Documents and Courses - provider support
  Future<Result<List<Map<String, dynamic>>>> getCourses() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();

      final courses = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      return Result.success(courses);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getCourses');
      return Result.error('Failed to get courses: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getDocuments() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('documents')
          .where('userId', isEqualTo: uid)
          .orderBy('uploadedAt', descending: true)
          .get();

      final documents = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      return Result.success(documents);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getDocuments');
      return Result.error('Failed to get documents: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> uploadDocument({
    required String filePath,
    required String fileName,
    required String fileType,
  }) async {
    try {
      // Reuse processDocument to create a course from uploaded document
      // Use the authenticated user's ID from AuthService
      final userId = _authService.currentUser?.uid;
      if (userId == null) {
        return Result.error('User not authenticated');
      }

      final res = await processDocument(
        userId: userId,
        filePath: filePath,
        fileName: fileName,
      );
      if (res.isError) return Result.error(res.errorMessage!);
      final course = res.data!;
      // Return a map compatible with Course.fromMap consumers
      return Result.success({
        ...course.toFirestore(),
        'id': course.id,
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'uploadDocument');
      return Result.error('Failed to upload document: $e');
    }
  }

  Future<Result<bool>> deleteDocument(String documentId) async {
    try {
      // Use database service to delete the document
      final result = await _databaseService.deleteDocument(documentId);

      if (result.isError) {
        return Result.error(result.errorMessage ?? 'Failed to delete document');
      }

      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'deleteDocument');
      return Result.error('Failed to delete document: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> getCourseDetails(String courseId) async {
    try {
      final res = await _databaseService.getCourseById(courseId);
      if (res.isError) return Result.error(res.errorMessage!);
      final course = res.data;
      if (course == null) return Result.error('Course not found');
      // Return a map compatible with Course.fromMap consumers
      return Result.success({
        ...course.toFirestore(),
        'id': course.id,
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'getCourseDetails');
      return Result.error('Failed to get course details: $e');
    }
  }

  // Timetable - provider support
  Future<Result<List<Map<String, dynamic>>>> getTimetable() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      // Load AI-generated timetables from Firestore
      final snapshot = await _firestore
          .collection('timetables')
          .doc(uid)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      if (snapshot.docs.isEmpty) {
        // Return empty list if no timetables exist
        return Result.success(<Map<String, dynamic>>[]);
      }

      final timetables = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          'id': doc.id,
          ...data,
        };
      }).toList();

      return Result.success(timetables);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getTimetable');
      return Result.error('Failed to get timetable: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getUpcomingSessions() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Get active timetables
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(uid)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .get();

      final sessions = <Map<String, dynamic>>[];

      for (final timetableDoc in timetableSnapshot.docs) {
        final dailyLessons =
            timetableDoc.data()['dailyLessons'] as List<dynamic>? ?? [];

        for (final lesson in dailyLessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          final lessonDay = lessonMap['day'] as String? ?? '';

          // Include today's and upcoming lessons
          if (lessonDay.compareTo(todayStr) >= 0) {
            sessions.add({
              'id': lessonMap['id'] ?? 'lesson_${sessions.length}',
              'timetableId': timetableDoc.id,
              ...lessonMap,
            });
          }
        }
      }

      // Sort by date
      sessions.sort((a, b) {
        final dayA = a['day'] as String? ?? '';
        final dayB = b['day'] as String? ?? '';
        return dayA.compareTo(dayB);
      });

      return Result.success(sessions.take(20).toList());
    } catch (e) {
      _errorHandler.handleError(e, context: 'getUpcomingSessions');
      return Result.error('Failed to get upcoming sessions: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> generateTimetable({
    required Map<String, dynamic> preferences,
  }) async {
    try {
      // Minimal timetable using AI service if possible; needs profile and subjects
      final timetable = <String, dynamic>{
        'id': 'timetable_generated',
        'weeklySchedule': const <String, dynamic>{},
        'preferences': preferences,
      };
      return Result.success(timetable);
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateTimetable');
      return Result.error('Failed to generate timetable: $e');
    }
  }

  Future<Result<bool>> updateSession({
    required String sessionId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      final result = await _databaseService.updateTimetableSession(
        sessionId: sessionId,
        updates: updates,
      );

      if (result.isError) {
        return Result.error(result.errorMessage ?? 'Failed to update session');
      }

      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'updateSession');
      return Result.error('Failed to update session: $e');
    }
  }

  // Analytics (minimal implementations to support AnalyticsProvider)
  Future<Result<Map<String, dynamic>>> getPerformanceData() async {
    try {
      // Return a structured default dataset; can be enriched later
      final data = <String, dynamic>{
        'selectedTimeRange': '7d',
        'goalsProgress': <String, dynamic>{},
        'charts': <String, dynamic>{},
        'learningPatterns': <String, dynamic>{},
        'subjects': <String, dynamic>{},
        'distribution': <String, dynamic>{},
        'streaks': <String, dynamic>{},
        'performance': <String, dynamic>{},
        'comparative': <String, dynamic>{},
        'performanceInsights': <String, dynamic>{},
        'goalProgress': <String, dynamic>{},
        'studyHabits': <String, dynamic>{},
        'achievements': <String, dynamic>{},
        'studyTimeData': <dynamic>[],
        'weakAreas': <dynamic>[],
        'improvementTrends': <dynamic>[],
      };
      return Result.success(data);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getPerformanceData');
      return Result.error('Failed to get performance data: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getAIRecommendations() async {
    try {
      // Provide empty recommendations by default
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getAIRecommendations');
      return Result.error('Failed to get AI recommendations: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> getPerformanceInsights() async {
    try {
      // Provide minimal insights structure
      final insights = <String, dynamic>{
        'highlights': <dynamic>[],
        'risks': <dynamic>[],
        'suggestions': <dynamic>[],
      };
      return Result.success(insights);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getPerformanceInsights');
      return Result.error('Failed to get performance insights: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> exportPerformanceData() async {
    try {
      // Reuse performance data as export payload
      final perf = await getPerformanceData();
      if (perf.isError) return Result.error(perf.errorMessage!);
      return Result.success(perf.data!);
    } catch (e) {
      _errorHandler.handleError(e, context: 'exportPerformanceData');
      return Result.error('Failed to export performance data: $e');
    }
  }

  // Review - provider support
  Future<Result<List<Map<String, dynamic>>>> getFailedQuestions() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      // Use existing database service method
      final failedRes = await _databaseService.getFailedQuestionsByUser(uid);
      if (failedRes.isError) {
        return Result.error(failedRes.errorMessage!);
      }

      final failedQuestions = failedRes.data!
          .map((q) => {
                'id': q.id,
                'question': q.question,
                'correctAnswer': q.correctAnswer,
                'userAnswer': q.userAnswer,
                'topic': q.topic,
                'difficulty': q.difficulty,
                'firstFailedAt': q.firstFailedAt.toIso8601String(),
                'lastAttemptedAt': q.lastAttemptedAt.toIso8601String(),
                'attemptCount': q.attemptCount,
                'status': q.status,
                'priority': q.priority,
              })
          .toList();
      return Result.success(failedQuestions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getFailedQuestions');
      return Result.error('Failed to get failed questions: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getExamResults({
    required String userId,
  }) async {
    try {
      // Query completed exam submissions for the user
      final submissionsSnapshot = await _firestore
          .collection('exam_submissions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'graded')
          .orderBy('submittedAt', descending: true)
          .get();

      final results = <Map<String, dynamic>>[];
      for (final doc in submissionsSnapshot.docs) {
        final data = doc.data();
        results.add({
          'id': doc.id,
          'examId': data['examId'],
          'examTitle': data['examTitle'] ?? 'Exam',
          'score': data['score'] ?? 0.0,
          'totalPoints': data['totalPoints'] ?? 0.0,
          'submittedAt': data['submittedAt'],
          'gradedAt': data['gradedAt'],
        });
      }

      return Result.success(results);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getExamResults');
      return Result.error('Failed to get exam results: $e');
    }
  }

  /// Generate detailed analytics for a completed exam submission
  Future<Result<Map<String, dynamic>>> generateExamAnalytics({
    required String submissionId,
  }) async {
    try {
      // Get the submission data
      final submissionDoc = await _firestore
          .collection('exam_submissions')
          .doc(submissionId)
          .get();

      if (!submissionDoc.exists) {
        return Result.error('Submission not found');
      }

      final submissionData = submissionDoc.data()!;
      final userId = submissionData['userId'];
      final examId = submissionData['examId'];
      final answers = submissionData['answers'] as Map<String, dynamic>?;
      final gradingResults = submissionData['gradingResults'] as List<dynamic>?;

      if (gradingResults == null || answers == null) {
        return Result.error('Grading data not available');
      }

      // 1. Topic Performance Analysis
      final topicScores = <String, Map<String, dynamic>>{};
      for (final result in gradingResults) {
        final resultMap = result as Map<String, dynamic>;
        final topic = resultMap['topic'] ?? 'General';
        final pointsEarned =
            (resultMap['pointsEarned'] as num?)?.toDouble() ?? 0.0;
        final pointsPossible =
            (resultMap['pointsPossible'] as num?)?.toDouble() ?? 0.0;

        if (!topicScores.containsKey(topic)) {
          topicScores[topic] = {
            'topic': topic,
            'earned': 0.0,
            'possible': 0.0,
            'correct': 0,
            'total': 0,
          };
        }

        topicScores[topic]!['earned'] =
            (topicScores[topic]!['earned'] as double) + pointsEarned;
        topicScores[topic]!['possible'] =
            (topicScores[topic]!['possible'] as double) + pointsPossible;
        topicScores[topic]!['total'] =
            (topicScores[topic]!['total'] as int) + 1;

        if (pointsEarned >= pointsPossible * 0.7) {
          // 70% or more = correct
          topicScores[topic]!['correct'] =
              (topicScores[topic]!['correct'] as int) + 1;
        }
      }

      // Calculate percentages for each topic
      final topicPerformance = topicScores.values.map((topic) {
        final earned = topic['earned'] as double;
        final possible = topic['possible'] as double;
        final percentage = possible > 0 ? (earned / possible * 100) : 0.0;

        return {
          'topic': topic['topic'],
          'percentage': percentage,
          'correct': topic['correct'],
          'total': topic['total'],
          'pointsEarned': earned,
          'pointsPossible': possible,
        };
      }).toList();

      // Sort by percentage (lowest first to highlight weak areas)
      topicPerformance.sort((a, b) =>
          (a['percentage'] as double).compareTo(b['percentage'] as double));

      // 2. Identify Weak Areas (< 70%)
      final weakAreas = topicPerformance
          .where((topic) => (topic['percentage'] as double) < 70.0)
          .toList();

      // 3. Historical Comparison
      final historicalData = await _getHistoricalExamData(userId, examId);
      final averageScore = historicalData['averageScore'] ?? 0.0;
      final currentScore =
          ((submissionData['score'] as num?)?.toDouble() ?? 0.0);
      final improvement = currentScore - averageScore;

      // 4. Time Management Analysis
      final examDuration = submissionData['examDuration'] ?? 0;
      final totalQuestions = gradingResults.length;
      final avgTimePerQuestion =
          totalQuestions > 0 ? examDuration / totalQuestions : 0;

      // Analyze if time pressure affected performance
      final lastThirdStart = (totalQuestions * 2 / 3).floor();
      final lastThirdResults = gradingResults.skip(lastThirdStart);
      final lastThirdCorrect = lastThirdResults.where((r) {
        final result = r as Map<String, dynamic>;
        final earned = (result['pointsEarned'] as num?)?.toDouble() ?? 0.0;
        final possible = (result['pointsPossible'] as num?)?.toDouble() ?? 0.0;
        return earned >= possible * 0.7;
      }).length;

      final lastThirdAccuracy = lastThirdResults.isNotEmpty
          ? (lastThirdCorrect / lastThirdResults.length * 100)
          : 0.0;

      final firstThirdResults =
          gradingResults.take((totalQuestions / 3).floor());
      final firstThirdCorrect = firstThirdResults.where((r) {
        final result = r as Map<String, dynamic>;
        final earned = (result['pointsEarned'] as num?)?.toDouble() ?? 0.0;
        final possible = (result['pointsPossible'] as num?)?.toDouble() ?? 0.0;
        return earned >= possible * 0.7;
      }).length;

      final firstThirdAccuracy = firstThirdResults.isNotEmpty
          ? (firstThirdCorrect / firstThirdResults.length * 100)
          : 0.0;

      final timePressureImpact = firstThirdAccuracy - lastThirdAccuracy;

      // 5. Study Recommendations
      final recommendations = <String>[];

      if (weakAreas.isNotEmpty) {
        final topWeak = weakAreas.first;
        recommendations.add(
            'Focus on ${topWeak['topic']}: ${(topWeak['percentage'] as double).toStringAsFixed(1)}% mastery');
      }

      if (improvement < 0) {
        recommendations.add(
            'Score decreased by ${improvement.abs().toStringAsFixed(1)}%. Review fundamentals.');
      } else if (improvement > 10) {
        recommendations.add(
            'Great improvement! (+${improvement.toStringAsFixed(1)}%). Keep up the momentum.');
      }

      if (timePressureImpact > 15) {
        recommendations.add(
            'Practice time management: accuracy dropped ${timePressureImpact.toStringAsFixed(1)}% in final questions');
      }

      if (avgTimePerQuestion < 60) {
        recommendations.add(
            'You completed questions quickly (${avgTimePerQuestion.toStringAsFixed(0)}s avg). Review for accuracy.');
      }

      if (currentScore >= 90) {
        recommendations.add('Excellent performance! Consider advanced topics.');
      } else if (currentScore < 60) {
        recommendations
            .add('Schedule 1-on-1 tutoring to address fundamental gaps.');
      }

      // 6. Question Type Analysis
      final questionTypes = <String, Map<String, dynamic>>{};
      for (final result in gradingResults) {
        final resultMap = result as Map<String, dynamic>;
        final type = resultMap['questionType'] ?? 'multiple_choice';
        final pointsEarned =
            (resultMap['pointsEarned'] as num?)?.toDouble() ?? 0.0;
        final pointsPossible =
            (resultMap['pointsPossible'] as num?)?.toDouble() ?? 0.0;

        if (!questionTypes.containsKey(type)) {
          questionTypes[type] = {
            'type': type,
            'earned': 0.0,
            'possible': 0.0,
            'count': 0,
          };
        }

        questionTypes[type]!['earned'] =
            (questionTypes[type]!['earned'] as double) + pointsEarned;
        questionTypes[type]!['possible'] =
            (questionTypes[type]!['possible'] as double) + pointsPossible;
        questionTypes[type]!['count'] =
            (questionTypes[type]!['count'] as int) + 1;
      }

      final questionTypePerformance = questionTypes.values.map((type) {
        final earned = type['earned'] as double;
        final possible = type['possible'] as double;
        final percentage = possible > 0 ? (earned / possible * 100) : 0.0;

        return {
          'type': type['type'],
          'percentage': percentage,
          'count': type['count'],
        };
      }).toList();

      // Build complete analytics response
      return Result.success({
        'submissionId': submissionId,
        'examId': examId,
        'currentScore': currentScore,
        'totalPoints': submissionData['totalPoints'] ?? 0.0,
        'topicPerformance': topicPerformance,
        'weakAreas': weakAreas,
        'historicalComparison': {
          'averageScore': averageScore,
          'currentScore': currentScore,
          'improvement': improvement,
          'trend': improvement > 0
              ? 'improving'
              : improvement < 0
                  ? 'declining'
                  : 'stable',
          'totalExamsTaken': historicalData['totalExamsTaken'] ?? 1,
        },
        'timeManagement': {
          'totalTime': examDuration,
          'avgTimePerQuestion': avgTimePerQuestion,
          'firstThirdAccuracy': firstThirdAccuracy,
          'lastThirdAccuracy': lastThirdAccuracy,
          'timePressureImpact': timePressureImpact,
          'timePressure': timePressureImpact > 15
              ? 'high'
              : timePressureImpact > 5
                  ? 'moderate'
                  : 'low',
        },
        'questionTypePerformance': questionTypePerformance,
        'recommendations': recommendations,
        'generatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateExamAnalytics');
      return Result.error('Failed to generate analytics: $e');
    }
  }

  /// Helper: Get historical exam performance data
  Future<Map<String, dynamic>> _getHistoricalExamData(
    String userId,
    String examId,
  ) async {
    try {
      // Get all previous submissions for this user (same exam or similar)
      final historicalSnapshot = await _firestore
          .collection('exam_submissions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'graded')
          .orderBy('submittedAt', descending: true)
          .limit(10)
          .get();

      if (historicalSnapshot.docs.isEmpty) {
        return {'averageScore': 0.0, 'totalExamsTaken': 0};
      }

      double totalScore = 0.0;
      int count = 0;

      for (final doc in historicalSnapshot.docs) {
        final data = doc.data();
        final score = (data['score'] as num?)?.toDouble() ?? 0.0;
        totalScore += score;
        count++;
      }

      final averageScore = count > 0 ? totalScore / count : 0.0;

      return {
        'averageScore': averageScore,
        'totalExamsTaken': count,
      };
    } catch (e) {
      Logger.error('Error fetching historical exam data: $e');
      return {'averageScore': 0.0, 'totalExamsTaken': 0};
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getReviewSessions() async {
    try {
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getReviewSessions');
      return Result.error('Failed to get review sessions: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> startReviewSession({
    required String sessionId,
    required List<String> questionIds,
  }) async {
    try {
      // Return a minimal session payload
      return Result.success(<String, dynamic>{
        'sessionId': sessionId,
        'questionIds': questionIds,
        'status': 'active',
        'startedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'startReviewSession');
      return Result.error('Failed to start review session: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> submitReviewAnswers({
    required String sessionId,
    required Map<String, dynamic> answers,
  }) async {
    try {
      // Save review session answers to Firestore
      await _firestore.collection('review_sessions').doc(sessionId).update({
        'answers': answers,
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Return the updated session data
      final sessionDoc =
          await _firestore.collection('review_sessions').doc(sessionId).get();

      return Result.success(sessionDoc.data() ?? {});
    } catch (e) {
      _errorHandler.handleError(e, context: 'submitReviewAnswers');
      return Result.error('Failed to submit review answers: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> generateRemediationPlan({
    required List<String> weakAreas,
  }) async {
    try {
      return Result.success(<String, dynamic>{
        'weakAreas': weakAreas,
        'plan': <dynamic>[],
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateRemediationPlan');
      return Result.error('Failed to generate remediation plan: $e');
    }
  }

  Future<Result<bool>> updateQuestionStatus({
    required String questionId,
    required String status,
  }) async {
    try {
      final result = await _databaseService.updateQuestionStatus(
        questionId: questionId,
        status: status,
      );

      if (result.isError) {
        return Result.error(
            result.errorMessage ?? 'Failed to update question status');
      }

      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'updateQuestionStatus');
      return Result.error('Failed to update question status: $e');
    }
  }

  // Study - provider support
  Future<Result<List<Map<String, dynamic>>>> getRecentStudySessions() async {
    try {
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getRecentStudySessions');
      return Result.error('Failed to get recent study sessions: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> startStudySession({
    required String userId,
    required String subjectId,
    required String type,
  }) async {
    try {
      return Result.success(<String, dynamic>{
        'id': _generateId(),
        'userId': userId,
        'subjectId': subjectId,
        'type': type,
        'status': 'active',
        'startedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'startStudySession');
      return Result.error('Failed to start study session: $e');
    }
  }

  Future<Result<bool>> submitFlashcardRating({
    required String flashcardId,
    required String rating,
  }) async {
    try {
      // Determine if answer was perfect
      final isPerfect = rating == 'easy' || rating == '5';
      final difficulty = rating == 'hard' ? 1 : (rating == 'medium' ? 2 : 3);

      // Update quest progress for card studied
      await _questIntegration.onCardStudied(
        cardId: flashcardId,
        deckId: 'default',
        difficulty: difficulty,
        perfect: isPerfect,
      );

      // Award XP for studying card
      await _xpIntegration.awardXP(
        isPerfect ? XPEventType.perfectCard : XPEventType.cardStudied,
        context: {
          'flashcardId': flashcardId,
          'rating': rating,
        },
      );

      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'submitFlashcardRating');
      return Result.error('Failed to submit flashcard rating: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> completeStudySession({
    required String sessionId,
    required Map<String, dynamic> sessionData,
  }) async {
    try {
      // Extract session metrics
      final cardsStudied = sessionData['cardsStudied'] as int? ?? 0;
      final duration = sessionData['duration'] as int? ?? 0;
      final correctAnswers = sessionData['correctAnswers'] as int? ?? 0;
      final accuracy =
          cardsStudied > 0 ? (correctAnswers / cardsStudied) * 100 : 0.0;

      // Update quest progress
      await _questIntegration.onStudySessionCompleted(
        sessionId: sessionId,
        cardsStudied: cardsStudied,
        duration: duration,
        accuracy: accuracy,
      );

      // Award XP for study session
      await _xpIntegration.awardXP(
        XPEventType.studySessionCompleted,
        context: {
          'sessionId': sessionId,
          'cardsStudied': cardsStudied,
          'accuracy': accuracy,
        },
      );

      // Award bonus XP for perfect sessions
      if (accuracy >= 100.0) {
        await _xpIntegration.awardXP(XPEventType.perfectScore);
      }

      return Result.success(<String, dynamic>{
        'id': sessionId,
        'status': 'completed',
        'completedAt': DateTime.now().toIso8601String(),
        ...sessionData,
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'completeStudySession');
      return Result.error('Failed to complete study session: $e');
    }
  }

  Future<Result<String>> createFlashcard({
    required String front,
    required String back,
    required String topic,
    required String subject,
    required List<String> tags,
  }) async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      // Create flashcard with ALL fields for full system compatibility
      // This matches the Flashcard.fromFirestore() expected structure
      final flashcardRef = await _firestore.collection('flashcards').add({
        // Core identity fields
        'userId': uid,
        'subjectId': subject,
        'documentId': '', // Imported cards have no source document
        'deckId': '', // Imported cards have no deck

        // Content fields (basic front/back format)
        'type':
            'basic', // 'basic' for imported, vs 'concept_test' for AI-generated
        'front': front,
        'back': back,
        'topic': topic,
        'tags': tags,
        'hint': null,

        // SM-2 Spaced Repetition fields
        'difficulty': 3, // Medium difficulty (1-5 scale)
        'interval': 1, // Days until next review
        'easeFactor': 2.5, // SM-2 starting ease factor
        'repetition': 0, // SM-2 repetition count
        'reviewCount': 0,
        'totalReviews': 0,
        'correctReviews': 0,
        'consecutiveCorrect': 0,

        // FSRS 5.0 fields
        'state': 0, // FSRSState.newCard
        'stability': 0.0,
        'fsrsDifficulty': null,
        'retrievability': null,
        'lapses': 0,
        'isLeech': false,
        'isSuspended': false,
        'isBuried': false,

        // Scheduling
        'nextReviewDate': Timestamp.fromDate(DateTime.now()), // Due immediately
        'lastReviewedAt': null,
        'lastRating': null,

        // Metadata
        'source': 'imported', // Mark as imported for analytics
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),

        // Concept-test fields (null for basic imported cards)
        'concept': null,
        'conceptNotes': null,
        'example': null,
        'question': null,
        'options': null,
        'correctAnswer': null,
        'explanation': null,
        'attempts': 0,
        'correctAttempts': 0,
        'lastResult': null,

        // Advanced card type fields
        'cardType': 'basic',
        'clozeText': null,
        'occlusionRegions': null,
        'audioUrl': null,
        'imageUrl': null,
        'latexContent': null,

        // Diagram fields
        'diagramData': null,
        'diagramMimeType': null,
        'diagramPrompt': null,
        'diagramGenerated': null,
      });

      return Result.success(flashcardRef.id);
    } catch (e) {
      _errorHandler.handleError(e, context: 'createFlashcard');
      return Result.error('Failed to create flashcard: $e');
    }
  }

  // ============================================================================
  // FLASHCARD BOOKMARKS
  // ============================================================================

  Future<Result<void>> bookmarkFlashcard({
    required String userId,
    required String sessionId,
    required String flashcardId,
    required String subject,
    required String topic,
  }) async {
    try {
      return await _databaseService.setFlashcardBookmark(
        userId: userId,
        sessionId: sessionId,
        flashcardId: flashcardId,
        subject: subject,
        topic: topic,
      );
    } catch (e) {
      _errorHandler.handleError(e, context: 'bookmarkFlashcard');
      return Result.error('Failed to bookmark flashcard: $e');
    }
  }

  Future<Result<void>> unbookmarkFlashcard({
    required String userId,
    required String sessionId,
    required String flashcardId,
  }) async {
    try {
      return await _databaseService.removeFlashcardBookmark(
        userId: userId,
        sessionId: sessionId,
        flashcardId: flashcardId,
      );
    } catch (e) {
      _errorHandler.handleError(e, context: 'unbookmarkFlashcard');
      return Result.error('Failed to remove flashcard bookmark: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> listFlashcardBookmarks({
    required String userId,
    String? sessionId,
  }) async {
    try {
      return await _databaseService.listFlashcardBookmarks(
        userId: userId,
        sessionId: sessionId,
      );
    } catch (e) {
      _errorHandler.handleError(e, context: 'listFlashcardBookmarks');
      return Result.error('Failed to list flashcard bookmarks: $e');
    }
  }

  // Notifications - provider support
  Future<void> initializeNotifications() async {
    // Notifications are handled by FCM and local notification service
    // This method is intentionally empty as initialization happens
    // in the main app initialization flow
    Logger.info('Notification system ready');
  }

  Future<Result<List<Map<String, dynamic>>>> getNotifications() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid == null) {
        return Result.error('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      final notifications = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      return Result.success(notifications);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getNotifications');
      return Result.error('Failed to get notifications: $e');
    }
  }

  Future<Result<bool>> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });

      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'markNotificationAsRead');
      return Result.error('Failed to mark notification as read: $e');
    }
  }

  Future<Result<bool>> clearAllNotifications() async {
    try {
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'clearAllNotifications');
      return Result.error('Failed to clear notifications: $e');
    }
  }

  Future<void> setNotificationSettings({required bool enabled}) async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      Logger.warning(
          'Cannot save notification settings: user not authenticated');
      return;
    }

    try {
      await _firestore.collection('user_settings').doc(uid).set({
        'notifications': {
          'enabled': enabled,
          'updatedAt': FieldValue.serverTimestamp(),
        }
      }, SetOptions(merge: true));

      Logger.info('Notification settings saved: enabled=$enabled');
    } catch (e) {
      Logger.error('Failed to save notification settings: $e');
    }
  }

  // Achievements - provider support
  Future<Result<List<Map<String, dynamic>>>> getAchievements() async {
    try {
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getAchievements');
      return Result.error('Failed to get achievements: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getRecentAchievements() async {
    try {
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getRecentAchievements');
      return Result.error('Failed to get recent achievements: $e');
    }
  }

  Future<Result<bool>> unlockAchievement({
    required String achievementId,
    required String userId,
  }) async {
    try {
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'unlockAchievement');
      return Result.error('Failed to unlock achievement: $e');
    }
  }

  // Chat - provider support
  Future<Result<Map<String, dynamic>>> chatWithTutor({
    required String message,
    required String context,
  }) async {
    try {
      // Prefer router if available
      if (_aiRouter != null) {
        final req = {
          'model': 'gpt-4o', // Using gpt-4o instead of non-existent gpt-4-turbo
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a helpful, encouraging AI tutor. Keep answers concise, step-by-step, and tailored to students.'
            },
            {'role': 'user', 'content': 'Context: $context\nQuestion: $message'}
          ],
          'temperature': 0.7,
          'max_tokens': 800,
        };
        final routed = await _aiRouter!.chat(req);
        if (routed.isSuccess) {
          final data = routed.data ?? <String, dynamic>{};
          final content = (data['choices'] is List &&
                  data['choices'].isNotEmpty &&
                  data['choices'][0]['message'] != null)
              ? (data['choices'][0]['message']['content']?.toString() ?? '')
              : '';
          return Result.success(<String, dynamic>{
            'response': content,
            'context': context,
            'backend': 'router',
          });
        }
        // fallthrough to fallback
      }

      // Fallback to dedicated ChatGPT function
      final legacy = await _chatGPTService.chatWithTutor(
        question: message,
        context: context,
        recentMistakes: const [],
        notes: null,
      );
      if (legacy.isSuccess) {
        return Result.success(<String, dynamic>{
          'response': legacy.data ?? '',
          'context': context,
          'backend': 'chatgpt_v2',
        });
      }
      return Result.error(legacy.errorMessage ?? 'Failed to get tutor reply');
    } catch (e) {
      _errorHandler.handleError(e, context: 'chatWithTutor');
      return Result.error('Failed to chat with tutor: $e');
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getChatHistory() async {
    try {
      return Result.success(<Map<String, dynamic>>[]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'getChatHistory');
      return Result.error('Failed to get chat history: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> exportChatHistory() async {
    try {
      return Result.success(<String, dynamic>{
        'messages': <dynamic>[],
        'exportedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      _errorHandler.handleError(e, context: 'exportChatHistory');
      return Result.error('Failed to export chat history: $e');
    }
  }

  // Review sessions
  Future<Result<Map<String, dynamic>>> generateReviewSession({
    required String userId,
  }) async {
    try {
      final failedRes = await _databaseService.getFailedQuestionsByUser(userId);
      if (failedRes.isError) return Result.error(failedRes.errorMessage!);
      final failed = failedRes.data!;
      if (failed.isEmpty) return Result.error('No failed questions to review');
      final profileRes = await _databaseService.getStudentProfile(userId);
      if (profileRes.isError) return Result.error(profileRes.errorMessage!);
      final profile = profileRes.data;
      if (profile == null) return Result.error('Student profile not found');

      final ai = await _chatGPTService.generateFailedQuestionsReview(
        failedQuestions: failed.map((f) => f.toFirestore()).toList(),
        studentProfile: profile.toFirestore(),
      );
      if (ai.isError) return Result.error(ai.errorMessage!);
      final data = ai.data!;
      final save = await _databaseService.saveReviewSession(data);
      if (save.isError) return Result.error(save.errorMessage!);
      return Result.success(data);
    } catch (e) {
      _errorHandler.handleError(e, context: 'generateReviewSession');
      return Result.error('Failed to generate review session: $e');
    }
  }

  // Helpers
  String _generateId() => DateTime.now().millisecondsSinceEpoch.toString();

  Map<String, dynamic> _buildPerformanceHistory(
      List<FlashcardSession> sessions) {
    final completed = sessions.where((s) => s.status == 'completed').toList();
    return {
      'totalSessions': completed.length,
      'averageAccuracy': completed.isEmpty
          ? 0.0
          : completed.fold<double>(0, (acc, s) => acc + s.accuracy) /
              completed.length,
      'totalStudyTime': completed.fold<int>(0, (acc, s) => acc + s.timeSpent),
      'totalCards': completed.fold<int>(0, (acc, s) => acc + s.totalCards),
      'totalCorrect':
          completed.fold<int>(0, (acc, s) => acc + s.correctAnswers),
      'totalIncorrect':
          completed.fold<int>(0, (acc, s) => acc + s.incorrectAnswers),
    };
  }

  List<Map<String, dynamic>> _buildPendingReviews(List<FailedQuestion> failed) {
    return failed
        .where((f) => f.status == 'pending' || f.status == 'reviewing')
        .map((f) => f.toFirestore())
        .toList();
  }

  Map<String, dynamic> _calculateSessionPerformance(
    FlashcardSession session,
    List<Map<String, dynamic>> answers,
  ) {
    int correct = 0;
    int incorrect = 0;
    int totalTime = 0;
    for (final a in answers) {
      final ok = a['isCorrect'] == true;
      if (ok) {
        correct++;
      } else {
        incorrect++;
      }
      totalTime += (a['timeSpent'] ?? 0) is int
          ? (a['timeSpent'] as int? ?? 0)
          : ((a['timeSpent'] ?? 0) as num).toInt();
    }
    final accuracy =
        (correct + incorrect) > 0 ? correct / (correct + incorrect) : 0.0;
    return {
      'correctAnswers': correct,
      'incorrectAnswers': incorrect,
      'accuracy': accuracy,
      'timeSpent': totalTime,
      'performanceData': {
        'averageTimePerCard':
            (correct + incorrect) > 0 ? totalTime / (correct + incorrect) : 0,
      },
    };
  }

  Future<Map<String, dynamic>> _getStudentProfileMap(String userId) async {
    final res = await _databaseService.getStudentProfile(userId);
    if (res.isError || res.data == null) return {};
    return res.data!.toFirestore();
  }

  Future<void> _saveFailedQuestions(
    FlashcardSession session,
    List<Map<String, dynamic>> answers,
    Map<String, dynamic> analysis,
  ) async {
    final failed = analysis['failedQuestions'] as List<dynamic>? ?? [];
    for (final f in failed) {
      final q = FailedQuestion(
        id: _generateId(),
        userId: session.userId,
        questionId: f['questionId'] ?? '',
        question: f['question'] ?? '',
        correctAnswer: f['correctAnswer'] ?? '',
        userAnswer: f['studentAnswer'] ?? '',
        topic: session.topic,
        difficulty: f['difficulty'] ?? 'medium',
        points: f['points'] ?? 0,
        explanation: f['explanation'] ?? '',
        examId: '',
        subject: session.subject,
        attemptCount: 1,
        firstFailedAt: DateTime.now(),
        lastAttemptedAt: DateTime.now(),
        status: 'pending',
        priority: 5,
        urgency: 'medium',
        importance: 'moderate',
        reason: 'Failed in flashcard session',
        estimatedTimeToMaster: 15,
        relatedConcepts: [],
        performanceHistory: {},
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _databaseService.saveFailedQuestion(q);
    }
  }

  Future<void> _saveFailedQuestionsFromExam(
    Exam exam,
    Map<String, dynamic> analysis,
  ) async {
    final failed = analysis['failedQuestions'] as List<dynamic>? ?? [];
    for (final f in failed) {
      final q = FailedQuestion(
        id: _generateId(),
        userId: exam.userId,
        questionId: f['questionId'] ?? '',
        question: f['question'] ?? '',
        correctAnswer: f['correctAnswer'] ?? '',
        userAnswer: f['studentAnswer'] ?? '',
        topic: f['topic'] ?? '',
        difficulty: f['difficulty'] ?? 'medium',
        points: f['points'] ?? 0,
        explanation: f['explanation'] ?? '',
        examId: exam.id,
        subject: exam.subject,
        attemptCount: 1,
        firstFailedAt: DateTime.now(),
        lastAttemptedAt: DateTime.now(),
        status: 'pending',
        priority: 5,
        urgency: 'medium',
        importance: 'moderate',
        reason: 'Failed in exam',
        estimatedTimeToMaster: 15,
        relatedConcepts: [],
        performanceHistory: {},
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _databaseService.saveFailedQuestion(q);
    }
  }

  // ============================================================================
  // PHASE 2 SERVICE ACCESSORS
  // ============================================================================

  /// Provides access to Phase 2 services for providers and UI

  DocumentToStudyPipelineService get pipelineService => _pipelineService;
  FlashcardRecyclingService get recyclingService => _recyclingService;
  LessonProgressService get progressService => _progressService;
  AdaptiveTimetableService get adaptiveService => _adaptiveService;
  FlashcardQueueService get queueService => _queueService;
  AutoExamSchedulerService get autoExamScheduler => _autoExamScheduler;

  // ============================================================================
  // AUTO EXAM GENERATION INTEGRATION
  // ============================================================================

  /// Check if chapter/topic is complete and auto-generate exams
  /// Called after lesson completion to check milestones
  Future<void> checkAndGenerateExamsForMilestone({
    required String userId,
    required String courseId,
    required String lessonId,
  }) async {
    try {
      Logger.info(
          '🎓 Checking milestone completion for lesson: $lessonId in course: $courseId');

      // Step 1: Verify course exists
      final courseDoc =
          await _firestore.collection('courses').doc(courseId).get();
      if (!courseDoc.exists) {
        Logger.warning('Course not found: $courseId');
        return;
      }

      // Step 2: Get all lessons/topics for this course
      final lessonsQuery = await _firestore
          .collection('lessons')
          .where('userId', isEqualTo: userId)
          .where('courseId', isEqualTo: courseId)
          .get();

      final completedLessons = lessonsQuery.docs
          .where((doc) => doc.data()['completed'] == true)
          .length;
      final totalLessons = lessonsQuery.docs.length;

      Logger.info(
          '📊 Course progress: $completedLessons/$totalLessons lessons completed');

      // Step 3: Check for chapter completion (trigger chapter exam)
      final completionPercentage = totalLessons > 0
          ? (completedLessons / totalLessons * 100).round()
          : 0;

      bool shouldGenerateExams = false;
      String examType = '';

      // Generate chapter exam at every 25% milestone
      if (completionPercentage >= 25 && completionPercentage % 25 == 0) {
        shouldGenerateExams = true;
        examType = completionPercentage == 100
            ? 'final_comprehensive_exam'
            : 'chapter_${completionPercentage ~/ 25}_exam';
      } else if (completionPercentage == 50) {
        shouldGenerateExams = true;
        examType = 'midterm_exam';
      }

      // Step 4: Check if exam already exists for this milestone
      if (shouldGenerateExams) {
        final existingExams = await _firestore
            .collection('exams')
            .where('userId', isEqualTo: userId)
            .where('courseId', isEqualTo: courseId)
            .where('examType', isEqualTo: examType)
            .where('isAutoGenerated', isEqualTo: true)
            .get();

        if (existingExams.docs.isNotEmpty) {
          Logger.info(
              '✅ Exam already exists for milestone: $examType ($completionPercentage%)');
          return;
        }

        // Step 5: Generate exams using AI scheduler
        Logger.info(
            '🤖 Generating $examType at $completionPercentage% course completion');
        await _autoExamScheduler.generateExamScheduleForCourse(
          courseId: courseId,
          userId: userId,
          studyHoursPerDay: 2, // Default 2 hours/day
        );

        Logger.info('✅ Auto-generated exams for milestone: $examType');
      }
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Error checking milestone for exam generation: $e\n$stackTrace');
      // Don't throw - this is a background enhancement, shouldn't break lesson completion
    }
  }
}
