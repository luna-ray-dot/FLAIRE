import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/weekly_schedule_config.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'gemini_service.dart';
import 'notifications/notification_service.dart';

/// Saturday Exam Scheduler Service
///
/// Automatically schedules weekly exams on Saturdays based on:
/// - Material covered during the week (Monday-Friday)
/// - Individual subject coverage and progress
/// - Time slots starting at 10:30 AM with 90-minute sessions
///
/// Schedule Pattern:
/// - Session 1: 10:30 - 12:00 (Subject A)
/// - Session 2: 12:00 - 13:30 (Subject B)
/// - Session 3: 13:30 - 15:00 (Subject C)
/// - etc.
///
/// Features:
/// - Auto-generates exams based on week's study content
/// - Uses Imagen 3 for diagram/visual question generation
/// - Sends notifications before exam sessions
/// - Tracks coverage percentage per subject
class SaturdayExamSchedulerService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;
  final GeminiService _geminiService;
  final NotificationService _notificationService;

  SaturdayExamSchedulerService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    GeminiService? geminiService,
    NotificationService? notificationService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _geminiService = geminiService ?? GeminiService(),
        _notificationService = notificationService ?? NotificationService();

  // =========================================================================
  // MAIN SCHEDULING METHODS
  // =========================================================================

  /// Schedule Saturday exams for a user based on their weekly study coverage
  ///
  /// This should be called:
  /// - Automatically on Friday evening (via Cloud Function)
  /// - Manually when user requests it
  /// - After timetable generation completes
  Future<SaturdayExamScheduleResult> scheduleWeeklyExams({
    required String userId,
    DateTime? targetSaturday,
  }) async {
    try {
      Logger.info('📅 Scheduling Saturday exams for user: $userId');

      // Determine which Saturday we're scheduling for
      final saturday = targetSaturday ??
          WeeklyScheduleConfig.getNextSaturday(DateTime.now());

      // Get the Monday-Friday of this week for coverage analysis
      final weekStart = saturday.subtract(const Duration(days: 5)); // Monday
      final weekEnd = saturday.subtract(const Duration(days: 1)); // Friday

      // Step 1: Get subjects being studied this week
      final subjects = await _getActiveSubjects(userId);
      if (subjects.isEmpty) {
        return SaturdayExamScheduleResult(
          success: false,
          error: 'No active subjects found for exam scheduling',
          saturday: saturday,
        );
      }

      // Step 2: Calculate coverage for each subject
      final coverageList = await _calculateWeeklyCoverage(
        userId: userId,
        subjects: subjects,
        weekStart: weekStart,
        weekEnd: weekEnd,
      );

      if (coverageList.isEmpty) {
        return SaturdayExamScheduleResult(
          success: false,
          error: 'No study coverage found this week',
          saturday: saturday,
        );
      }

      // Step 3: Calculate exam time slots
      final subjectNames = coverageList.map((c) => c.subject).toList();
      final coveragePercentages =
          coverageList.map((c) => c.coveragePercentage).toList();

      final timeSlots = WeeklyScheduleConfig.calculateExamTimeSlots(
        saturdayDate: saturday,
        subjects: subjectNames,
        coveragePercentages: coveragePercentages,
      );

      // Step 4: Generate and schedule each exam
      final scheduledExams = <ScheduledExam>[];
      for (int i = 0; i < timeSlots.length; i++) {
        final slot = timeSlots[i];
        final coverage = coverageList[i];

        final exam = await _generateAndScheduleExam(
          userId: userId,
          timeSlot: slot,
          coverage: coverage,
        );

        if (exam != null) {
          scheduledExams.add(exam);
        }
      }

      // Step 5: Save exam schedule to Firestore
      await _saveExamSchedule(
        userId: userId,
        saturday: saturday,
        exams: scheduledExams,
        coverage: coverageList,
      );

      // Step 6: Schedule notifications
      await _scheduleExamNotifications(
        userId: userId,
        exams: scheduledExams,
      );

      Logger.info(
          '✅ Scheduled ${scheduledExams.length} exams for Saturday ${saturday.toIso8601String().split('T')[0]}');

      return SaturdayExamScheduleResult(
        success: true,
        saturday: saturday,
        scheduledExams: scheduledExams,
        subjectCoverage: coverageList,
      );
    } catch (e, stackTrace) {
      Logger.error('❌ Error scheduling Saturday exams: $e\n$stackTrace');
      return SaturdayExamScheduleResult(
        success: false,
        error: e.toString(),
        saturday: targetSaturday ??
            WeeklyScheduleConfig.getNextSaturday(DateTime.now()),
      );
    }
  }

  // =========================================================================
  // COVERAGE ANALYSIS
  // =========================================================================

  /// Get active subjects from user's timetable
  Future<List<Map<String, dynamic>>> _getActiveSubjects(String userId) async {
    try {
      // Get user's active timetable
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        // Try legacy timetable location
        final legacySnapshot = await _firestore
            .collection('timetables')
            .where('userId', isEqualTo: userId)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();

        if (legacySnapshot.docs.isEmpty) {
          return [];
        }

        final timetable = legacySnapshot.docs.first.data();
        return _extractSubjectsFromTimetable(timetable);
      }

      final timetable = timetableSnapshot.docs.first.data();
      return _extractSubjectsFromTimetable(timetable);
    } catch (e) {
      Logger.error('Error getting active subjects: $e');
      return [];
    }
  }

  /// Extract subjects from timetable data
  List<Map<String, dynamic>> _extractSubjectsFromTimetable(
      Map<String, dynamic> timetable) {
    final subjects = <String, Map<String, dynamic>>{};

    // Check exams field
    final exams = timetable['exams'] as List<dynamic>? ?? [];
    for (final exam in exams) {
      final examMap = exam as Map<String, dynamic>;
      final subject = examMap['subject'] as String?;
      final courseId = examMap['courseId'] as String?;
      if (subject != null && subject.isNotEmpty) {
        subjects[subject] = {
          'subject': subject,
          'courseId': courseId ?? '',
          'topics': List<String>.from(examMap['topics'] ?? []),
        };
      }
    }

    // Also check dailyLessons
    final dailyLessons = timetable['dailyLessons'] as List<dynamic>? ?? [];
    for (final day in dailyLessons) {
      final dayMap = day as Map<String, dynamic>;
      final lessons = dayMap['lessons'] as List<dynamic>? ?? [];
      for (final lesson in lessons) {
        final lessonMap = lesson as Map<String, dynamic>;
        final subject = lessonMap['subject'] as String?;
        if (subject != null &&
            subject.isNotEmpty &&
            !subjects.containsKey(subject)) {
          subjects[subject] = {
            'subject': subject,
            'courseId': lessonMap['courseId'] ?? '',
            'topics': [],
          };
        }
      }
    }

    return subjects.values.toList();
  }

  /// Calculate study coverage for each subject during the week
  Future<List<SubjectWeeklyCoverage>> _calculateWeeklyCoverage({
    required String userId,
    required List<Map<String, dynamic>> subjects,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    final coverageList = <SubjectWeeklyCoverage>[];

    for (final subjectData in subjects) {
      final subject = subjectData['subject'] as String;
      final courseId = subjectData['courseId'] as String? ?? '';

      // Get study sessions for this subject during the week
      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('subject', isEqualTo: subject)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .where('completedAt',
              isLessThanOrEqualTo: Timestamp.fromDate(weekEnd))
          .get();

      // Get lesson completions for this subject
      final lessonsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('lesson_completions')
          .where('subject', isEqualTo: subject)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .where('completedAt',
              isLessThanOrEqualTo: Timestamp.fromDate(weekEnd))
          .get();

      // Calculate metrics
      final topicsCovered = <String>{};
      int totalMinutes = 0;

      for (final doc in sessionsSnapshot.docs) {
        final data = doc.data();
        topicsCovered.add(data['topic'] as String? ?? 'General');
        totalMinutes += (data['durationMinutes'] as int? ?? 0);
      }

      for (final doc in lessonsSnapshot.docs) {
        final data = doc.data();
        topicsCovered.add(data['topic'] as String? ?? 'General');
      }

      // Get total planned lessons for percentage
      final plannedLessons = await _getPlannedLessonsCount(
        userId: userId,
        subject: subject,
        weekStart: weekStart,
        weekEnd: weekEnd,
      );

      final completedCount = lessonsSnapshot.docs.length;
      final coveragePercentage = plannedLessons > 0
          ? (completedCount / plannedLessons).clamp(0.0, 1.0)
          : (totalMinutes > 30 ? 0.5 : 0.2); // Fallback estimate

      coverageList.add(SubjectWeeklyCoverage(
        subject: subject,
        courseId: courseId,
        topicsCovered: topicsCovered.toList(),
        lessonsCompleted: completedCount,
        totalLessonsPlanned: plannedLessons,
        coveragePercentage: coveragePercentage,
        studyMinutes: totalMinutes,
        weekStart: weekStart,
        weekEnd: weekEnd,
      ));
    }

    // Sort by coverage (highest first - they get first exam slots)
    coverageList
        .sort((a, b) => b.coveragePercentage.compareTo(a.coveragePercentage));

    return coverageList;
  }

  /// Get count of planned lessons for a subject in a week
  Future<int> _getPlannedLessonsCount({
    required String userId,
    required String subject,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    try {
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (timetableSnapshot.docs.isEmpty) return 5; // Default

      final timetable = timetableSnapshot.docs.first.data();
      final dailyLessons = timetable['dailyLessons'] as List<dynamic>? ?? [];

      int count = 0;
      for (final day in dailyLessons) {
        final dayMap = day as Map<String, dynamic>;
        final dateStr = dayMap['date'] as String?;
        if (dateStr == null) continue;

        final date = DateTime.tryParse(dateStr);
        if (date == null) continue;

        if (date.isAfter(weekStart.subtract(const Duration(days: 1))) &&
            date.isBefore(weekEnd.add(const Duration(days: 1)))) {
          final lessons = dayMap['lessons'] as List<dynamic>? ?? [];
          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;
            if (lessonMap['subject'] == subject) {
              count++;
            }
          }
        }
      }

      return count > 0 ? count : 5; // Default to 5 if not found
    } catch (e) {
      return 5; // Default
    }
  }

  // =========================================================================
  // EXAM GENERATION
  // =========================================================================

  /// Generate and schedule a single exam for a time slot
  Future<ScheduledExam?> _generateAndScheduleExam({
    required String userId,
    required ExamTimeSlot timeSlot,
    required SubjectWeeklyCoverage coverage,
  }) async {
    try {
      Logger.info(
          '📝 Generating exam for ${timeSlot.subject} at ${timeSlot.formattedTimeRange}');

      // Generate exam questions using Claude
      final questions = await _generateExamQuestions(
        coverage: coverage,
        timeSlot: timeSlot,
      );

      if (questions.isEmpty) {
        Logger.warning('No questions generated for ${timeSlot.subject}');
        return null;
      }

      // Create exam ID
      final examId =
          'saturday_exam_${timeSlot.subject.toLowerCase().replaceAll(' ', '_')}_${timeSlot.startTime.millisecondsSinceEpoch}';

      // Create exam document
      final examData = {
        'examId': examId,
        'userId': userId,
        'type': 'saturday_weekly',
        'subject': timeSlot.subject,
        'courseId': coverage.courseId,
        'title':
            '${timeSlot.subject} Weekly Review - ${_formatDateShort(timeSlot.startTime)}',
        'description':
            'Weekly exam covering ${coverage.topicsCovered.length} topics studied this week',
        'sessionNumber': timeSlot.sessionNumber,
        'startTime': Timestamp.fromDate(timeSlot.startTime),
        'endTime': Timestamp.fromDate(timeSlot.endTime),
        'durationMinutes': timeSlot.durationMinutes,
        'questions': questions,
        'totalQuestions': questions.length,
        'totalPoints': questions.length * 4, // 4 points per question
        'passingScore': 70,
        'topicsCovered': coverage.topicsCovered,
        'coveragePercentage': coverage.coveragePercentage,
        'studyMinutesThisWeek': coverage.studyMinutes,
        'status': 'scheduled',
        'proctored': true,
        'createdAt': FieldValue.serverTimestamp(),
        'generatedBy': 'SaturdayExamScheduler',
      };

      // Save to Firestore
      await _firestore.collection('exams').doc(examId).set(examData);

      Logger.info('✅ Created exam $examId with ${questions.length} questions');

      return ScheduledExam(
        examId: examId,
        subject: timeSlot.subject,
        timeSlot: timeSlot,
        questionCount: questions.length,
        topicsCovered: coverage.topicsCovered,
      );
    } catch (e) {
      Logger.error('Error generating exam for ${timeSlot.subject}: $e');
      return null;
    }
  }

  /// Generate exam questions using Claude
  Future<List<Map<String, dynamic>>> _generateExamQuestions({
    required SubjectWeeklyCoverage coverage,
    required ExamTimeSlot timeSlot,
  }) async {
    try {
      final questionCount = coverage.recommendedQuestionCount;

      final prompt =
          '''Generate a comprehensive exam for the subject: ${coverage.subject}

Topics covered this week: ${coverage.topicsCovered.join(', ')}
Study time this week: ${coverage.studyMinutes} minutes
Coverage percentage: ${(coverage.coveragePercentage * 100).round()}%

Generate exactly $questionCount questions following this distribution:
- 40% Multiple Choice (with 4 options each)
- 30% Fill in the Blank
- 30% Short Answer (1-2 sentence response)

Difficulty Distribution:
- 40% Easy (foundational concepts)
- 40% Medium (application of concepts)
- 20% Hard (analysis and problem-solving)

For each question, provide:
1. Question text
2. Question type (multiple_choice, fill_blank, short_answer)
3. Difficulty (easy, medium, hard)
4. Correct answer
5. Options (for multiple choice only)
6. Explanation (why the answer is correct)
7. Topic tag (which topic it tests)

Respond ONLY with valid JSON array:
[
  {
    "questionText": "...",
    "type": "multiple_choice|fill_blank|short_answer",
    "difficulty": "easy|medium|hard",
    "correctAnswer": "...",
    "options": ["A", "B", "C", "D"],
    "explanation": "...",
    "topic": "...",
    "points": 4
  }
]''';

      final response = await _claudeService.chat(
        prompt,
        systemPrompt:
            'You are an expert exam creator. Generate high-quality, fair, and educational exam questions. Always respond with valid JSON only.',
        temperature: 0.5,
        maxTokens: 4096,
      );

      // Parse response
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;
      if (jsonStart == -1 || jsonEnd <= jsonStart) {
        throw FormatException('Invalid JSON response');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      final questions = List<Map<String, dynamic>>.from(
        (await _parseJson(jsonString)) as List,
      );

      // Add IDs to questions
      for (int i = 0; i < questions.length; i++) {
        questions[i]['id'] = 'q_${i + 1}';
        questions[i]['answered'] = false;
        questions[i]['userAnswer'] = null;
      }

      return questions;
    } catch (e) {
      Logger.error('Error generating exam questions: $e');
      // Return fallback questions
      return _generateFallbackQuestions(coverage);
    }
  }

  /// Generate fallback questions if AI fails
  List<Map<String, dynamic>> _generateFallbackQuestions(
      SubjectWeeklyCoverage coverage) {
    final questions = <Map<String, dynamic>>[];

    for (int i = 0; i < coverage.topicsCovered.length && i < 5; i++) {
      final topic = coverage.topicsCovered[i];
      questions.add({
        'id': 'q_${i + 1}',
        'questionText':
            'Explain the key concepts of $topic in ${coverage.subject}.',
        'type': 'short_answer',
        'difficulty': 'medium',
        'correctAnswer': 'Answers will vary based on topic understanding.',
        'options': null,
        'explanation': 'This question tests understanding of $topic.',
        'topic': topic,
        'points': 4,
        'answered': false,
        'userAnswer': null,
      });
    }

    return questions;
  }

  /// Generate visual diagram for exam questions using Gemini Imagen 3
  ///
  /// Creates educational diagrams for subjects that benefit from visual aids:
  /// - Science diagrams (chemistry, biology, physics)
  /// - Mathematical graphs and charts
  /// - Geography maps and formations
  /// - Historical timelines
  Future<String?> generateExamDiagram({
    required String subject,
    required String topic,
    required String questionContext,
  }) async {
    try {
      // Build a detailed prompt for educational diagram generation
      final imagePrompt = '''
Create a clear educational diagram for a $subject exam about "$topic".
Context: $questionContext

Requirements:
- Clean, professional academic style
- Clear labels and annotations
- High contrast for readability
- Educational and informative
- Suitable for exam question visual aid
''';

      Logger.info('Generating exam diagram with Imagen 3 for: $topic');

      final result = await _geminiService.generateImage(
        prompt: imagePrompt,
        numberOfImages: 1,
        aspectRatio: ImageAspectRatio.landscape,
      );

      if (result.isSuccess && result.data != null) {
        final imageResult = result.data!;
        if (imageResult.images.isNotEmpty) {
          Logger.info('Successfully generated exam diagram for: $topic');
          // Return base64 data URL for the first image
          final image = imageResult.images.first;
          return 'data:${image.mimeType};base64,${image.base64Data}';
        }
      }

      return null;
    } catch (e) {
      Logger.error('Error generating exam diagram: $e');
      return null;
    }
  }

  dynamic _parseJson(String jsonString) {
    return jsonDecode(jsonString);
  }

  // =========================================================================
  // PERSISTENCE & NOTIFICATIONS
  // =========================================================================

  /// Save the exam schedule to Firestore
  Future<void> _saveExamSchedule({
    required String userId,
    required DateTime saturday,
    required List<ScheduledExam> exams,
    required List<SubjectWeeklyCoverage> coverage,
  }) async {
    final scheduleId = 'schedule_${saturday.millisecondsSinceEpoch}';

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('saturday_exam_schedules')
        .doc(scheduleId)
        .set({
      'scheduleId': scheduleId,
      'saturday': Timestamp.fromDate(saturday),
      'examCount': exams.length,
      'exams': exams.map((e) => e.toMap()).toList(),
      'subjectCoverage': coverage.map((c) => c.toMap()).toList(),
      'firstExamStart': exams.isNotEmpty
          ? Timestamp.fromDate(exams.first.timeSlot.startTime)
          : null,
      'lastExamEnd': exams.isNotEmpty
          ? Timestamp.fromDate(exams.last.timeSlot.endTime)
          : null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Schedule notifications for upcoming exams
  Future<void> _scheduleExamNotifications({
    required String userId,
    required List<ScheduledExam> exams,
  }) async {
    for (final exam in exams) {
      // Send exam notification using the NotificationService
      await _notificationService.sendExamNotification(
        userId: userId,
        examTitle: '${exam.subject} Weekly Exam',
        examTime: exam.timeSlot.startTime,
      );

      // Also show local notification for immediate feedback
      await _notificationService.showLocalNotification(
        title: 'Exam Scheduled: ${exam.subject}',
        body:
            'Your ${exam.subject} exam is scheduled for Saturday at ${exam.timeSlot.formattedTimeRange}',
        payload: exam.examId,
      );
    }
  }

  // =========================================================================
  // HELPERS
  // =========================================================================

  String _formatDateShort(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}';
  }
}

// =========================================================================
// RESULT MODELS
// =========================================================================

/// Result of Saturday exam scheduling
class SaturdayExamScheduleResult {
  final bool success;
  final String? error;
  final DateTime saturday;
  final List<ScheduledExam> scheduledExams;
  final List<SubjectWeeklyCoverage> subjectCoverage;

  SaturdayExamScheduleResult({
    required this.success,
    this.error,
    required this.saturday,
    this.scheduledExams = const [],
    this.subjectCoverage = const [],
  });

  Map<String, dynamic> toMap() => {
        'success': success,
        'error': error,
        'saturday': saturday.toIso8601String(),
        'scheduledExams': scheduledExams.map((e) => e.toMap()).toList(),
        'subjectCoverage': subjectCoverage.map((c) => c.toMap()).toList(),
      };
}

/// A scheduled exam with time slot
class ScheduledExam {
  final String examId;
  final String subject;
  final ExamTimeSlot timeSlot;
  final int questionCount;
  final List<String> topicsCovered;

  const ScheduledExam({
    required this.examId,
    required this.subject,
    required this.timeSlot,
    required this.questionCount,
    required this.topicsCovered,
  });

  Map<String, dynamic> toMap() => {
        'examId': examId,
        'subject': subject,
        'timeSlot': timeSlot.toMap(),
        'questionCount': questionCount,
        'topicsCovered': topicsCovered,
      };

  factory ScheduledExam.fromMap(Map<String, dynamic> map) {
    return ScheduledExam(
      examId: map['examId'] ?? '',
      subject: map['subject'] ?? '',
      timeSlot: ExamTimeSlot.fromMap(map['timeSlot'] ?? {}),
      questionCount: map['questionCount'] ?? 0,
      topicsCovered: List<String>.from(map['topicsCovered'] ?? []),
    );
  }
}
