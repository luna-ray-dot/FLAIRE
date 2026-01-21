import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../config/weekly_schedule_config.dart';
import '../models/exam.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'algorithmic_flashcard_generator.dart';
import 'algorithmic_timetable_generator.dart';
import 'document_service.dart';
import 'gemini_service.dart';
import 'intelligent_course_scheduler.dart'; // ✅ NEW: Import intelligent scheduler

/// AI Timetable Service - Connects Exams → Timetable → AI Daily Lessons
///
/// This service orchestrates the complete workflow:
/// 1. User uploads exam schedule
/// 2. System analyzes uploaded study materials
/// 3. Claude generates personalized daily lesson plans (Monday-Friday only)
/// 4. Timetable is populated with AI-generated lessons
/// 5. Student receives daily study plan adapted to exam dates
///
/// Uses Claude Sonnet 4.5 for intelligent lesson planning based on:
/// - Exam dates and priorities
/// - Available study time
/// - Subject difficulty
/// - Student's learning pace
/// - Previously uploaded course materials
class AITimetableService {
  final ClaudeService _claudeService;
  // DocumentService reserved for future content extraction features
  // ignore: unused_field
  final DocumentService _documentService;
  final FirebaseFirestore _firestore;

  AITimetableService({
    required ClaudeService claudeService,
    required DocumentService documentService,
    FirebaseFirestore? firestore,
  })  : _claudeService = claudeService,
        _documentService = documentService,
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Generate AI-powered timetable from exam schedule
  ///
  /// Takes exam data and generates a complete study timetable with daily lessons
  ///
  /// [userId] - Student's user ID
  /// [exams] - List of upcoming exams with dates and subjects
  /// [studyHoursPerDay] - Available study hours per day
  /// [startDate] - When to start the study plan
  ///
  /// Returns a structured timetable with AI-generated lessons
  Future<Map<String, dynamic>> generateTimetableFromExams({
    required String userId,
    required List<Exam> exams,
    required int studyHoursPerDay,
    DateTime? startDate,
  }) async {
    try {
      Logger.info('Generating AI timetable for user: $userId');
      Logger.info('Number of exams: ${exams.length}');

      startDate ??= DateTime.now();

      // Step 1: Analyze exam schedule and priorities
      final examAnalysis = _analyzeExamSchedule(exams, startDate);
      Logger.info(
          'Exam analysis complete: ${examAnalysis['totalDays']} days until first exam');

      // Step 2: Fetch uploaded study materials for each subject
      final materials = await _fetchStudyMaterialsBySubject(userId, exams);
      Logger.info('Fetched materials for ${materials.length} subjects');

      // Step 3: Use Claude to generate optimal study distribution
      final studyPlan = await _generateStudyPlan(
        exams: exams,
        examAnalysis: examAnalysis,
        materials: materials,
        studyHoursPerDay: studyHoursPerDay,
        startDate: startDate,
      );

      // Step 4: Generate timetable ID for linking lessons and flashcards
      final timetableRef = _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc();
      final timetableId = timetableRef.id;

      // Extract courseId from first exam (if available)
      // Note: For multi-course timetables, each lesson will use its subject-specific courseId
      final primaryCourseId = exams.isNotEmpty ? exams.first.courseId : null;

      // Step 5: Generate daily lessons using Claude with auto-flashcard generation
      final dailyLessons = await _generateDailyLessons(
        studyPlan: studyPlan,
        materials: materials,
        userId: userId,
        timetableId: timetableId,
        courseId: primaryCourseId,
        exams: exams, // Pass exams for subject-specific courseId lookup
      );

      // NEW (CRITICAL #5): Detect conflicts with existing timetables
      final conflicts = await _detectTimetableConflicts(
        userId: userId,
        dailyLessons: dailyLessons,
        studyHoursPerDay: studyHoursPerDay,
      );

      // Step 6: Create and save timetable document with generated ID
      final timetable = {
        'id': timetableId, // Include ID for reference
        'userId': userId,
        'title': 'AI-Generated Exam Preparation',
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(examAnalysis['lastExamDate']),
        'totalDays': examAnalysis['totalDays'],
        'studyHoursPerDay': studyHoursPerDay,
        'exams': exams
            .map((e) => {
                  'id': e.id,
                  'subject': e.subject,
                  'title': e.title,
                  'date': e.startTime != null
                      ? Timestamp.fromDate(e.startTime!)
                      : null,
                  'topics': e.topics,
                  'courseId': e.courseId, // Include courseId for tracking
                })
            .toList(),
        'studyPlan': studyPlan,
        'dailyLessons': dailyLessons,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'generatedBy': 'Claude Sonnet 4.5',
        // NEW (CRITICAL #5): Include conflict information
        'conflicts': conflicts.isNotEmpty
            ? conflicts
                .map((c) => {
                      'date': c['date'],
                      'existingCourse': c['existingCourse'],
                      'existingHours': c['existingHours'],
                      'proposedHours': c['proposedHours'],
                      'totalHours': c['totalHours'],
                      'overlapType': c['overlapType'],
                    })
                .toList()
            : [],
        'hasConflicts': conflicts.isNotEmpty,
      };

      // Save to Firestore using pre-generated reference
      await timetableRef.set(timetable);

      // NEW (CRITICAL #5): Log conflicts for user notification
      if (conflicts.isNotEmpty) {
        Logger.warning(
            '⚠️ Timetable conflicts detected: ${conflicts.length} days with overlapping lessons');
        await _logTimetableConflicts(
          userId: userId,
          timetableId: timetableId,
          conflicts: conflicts,
        );
      }

      Logger.info(
          'AI timetable generated successfully with ${dailyLessons.length} daily lessons');
      Logger.info('Flashcard auto-generation initiated for all lessons');
      return timetable;
    } catch (e, stackTrace) {
      Logger.error('Error generating AI timetable: $e\n$stackTrace');
      rethrow;
    }
  }

  /// ✅ NEW: Generate AI-powered timetable WITH content analysis & intelligent scheduling
  ///
  /// This revolutionary method uses content analysis to create frequency-based schedules
  /// that mimic real school patterns (Mon/Wed/Fri for Math, Tue/Thu for History, etc.)
  ///
  /// [userId] - Student's user ID
  /// [exams] - List of upcoming exams
  /// [studyHoursPerDay] - Available study hours per day
  /// [contentAnalysis] - Result of content analysis (complexity, prerequisites, etc.)
  /// [frequency] - Recommended meeting frequency (2-5x per week)
  /// [timePreference] - Optimal time-of-day for this content type
  /// [startDate] - When to start (defaults to now)
  ///
  /// Returns intelligent frequency-based timetable
  Future<Map<String, dynamic>> generateTimetableFromExamsWithAnalysis({
    required String userId,
    required List<Exam> exams,
    required int studyHoursPerDay,
    required ContentAnalysisResult contentAnalysis,
    required FrequencyRecommendation frequency,
    required TimePreference timePreference,
    DateTime? startDate,
  }) async {
    try {
      Logger.info('🧠 Generating INTELLIGENT timetable for user: $userId');
      Logger.info('   Complexity: ${contentAnalysis.complexity}');
      Logger.info('   Frequency: ${frequency.sessionsPerWeek}x per week');
      Logger.info('   Optimal Time: ${timePreference.optimal}');

      startDate ??= DateTime.now();

      // Step 1: Calculate meeting dates based on frequency (not consecutive days!)
      final meetingDates = _calculateFrequencyBasedMeetingDates(
        startDate: startDate,
        frequency: frequency,
        totalSessionsNeeded: contentAnalysis.prerequisiteChain.length,
        examDate: exams.isNotEmpty && exams.first.startTime != null
            ? exams.first.startTime!
            : startDate.add(Duration(
                days: (contentAnalysis.estimatedHoursNeeded *
                        7 /
                        studyHoursPerDay)
                    .ceil())),
      );

      Logger.info(
          '📅 Schedule: ${meetingDates.length} sessions over ${meetingDates.last.difference(meetingDates.first).inDays} calendar days');

      // Step 2: Analyze exam schedule
      final examAnalysis = _analyzeExamSchedule(exams, startDate);

      // Step 3: Fetch study materials
      final materials = await _fetchStudyMaterialsBySubject(userId, exams);

      // Step 4: Generate study plan with frequency awareness
      final studyPlan = await _generateStudyPlan(
        exams: exams,
        examAnalysis: examAnalysis,
        materials: materials,
        studyHoursPerDay: studyHoursPerDay,
        startDate: startDate,
      );

      // Step 5: Generate timetable ID
      final timetableRef = _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc();
      final timetableId = timetableRef.id;

      final primaryCourseId = exams.isNotEmpty ? exams.first.courseId : null;

      // Step 6: Generate lessons using intelligent scheduling
      final dailyLessons = await _generateIntelligentLessons(
        meetingDates: meetingDates,
        contentAnalysis: contentAnalysis,
        frequency: frequency,
        timePreference: timePreference,
        studyPlan: studyPlan,
        materials: materials,
        userId: userId,
        timetableId: timetableId,
        courseId: primaryCourseId,
        exams: exams,
      );

      // Step 7: Detect conflicts
      final conflicts = await _detectTimetableConflicts(
        userId: userId,
        dailyLessons: dailyLessons,
        studyHoursPerDay: studyHoursPerDay,
      );

      // Step 8: Create timetable document
      final timetable = {
        'id': timetableId,
        'userId': userId,
        'title': 'AI-Generated Intelligent Schedule',
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(meetingDates.last),
        'totalDays': meetingDates.last.difference(startDate).inDays,
        'totalSessions': meetingDates.length, // NEW: Actual session count
        'studyHoursPerDay': studyHoursPerDay,
        'exams': exams
            .map((e) => {
                  'id': e.id,
                  'subject': e.subject,
                  'title': e.title,
                  'date': e.startTime != null
                      ? Timestamp.fromDate(e.startTime!)
                      : null,
                  'topics': e.topics,
                  'courseId': e.courseId,
                })
            .toList(),
        'studyPlan': studyPlan,
        'dailyLessons': dailyLessons,
        // NEW: Intelligent scheduling metadata
        'schedulingStrategy': {
          'type': 'frequency-based',
          'complexity': contentAnalysis.complexity.toString().split('.').last,
          'frequency': frequency.frequency.toString().split('.').last,
          'sessionsPerWeek': frequency.sessionsPerWeek,
          'minutesPerSession': frequency.minutesPerSession,
          'optimalTime': timePreference.optimal.toString().split('.').last,
          'rationale': frequency.rationale,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'generatedBy': 'Claude Sonnet 4.5 + Intelligent Scheduler',
        'conflicts': conflicts.isNotEmpty
            ? conflicts
                .map((c) => {
                      'date': c['date'],
                      'existingCourse': c['existingCourse'],
                      'existingHours': c['existingHours'],
                      'proposedHours': c['proposedHours'],
                      'totalHours': c['totalHours'],
                      'overlapType': c['overlapType'],
                    })
                .toList()
            : [],
      };

      // Save to Firestore
      await timetableRef.set(timetable);

      Logger.info(
          '✅ Intelligent timetable generated successfully with ${dailyLessons.length} session days');

      if (conflicts.isNotEmpty) {
        Logger.info(
            '⚠️ Timetable conflicts detected: ${conflicts.length} days with overlapping lessons');
      }

      return timetable;
    } catch (e, stackTrace) {
      Logger.error('Failed to generate intelligent timetable: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Helper: Calculate meeting dates based on frequency (not consecutive!)
  List<DateTime> _calculateFrequencyBasedMeetingDates({
    required DateTime startDate,
    required FrequencyRecommendation frequency,
    required int totalSessionsNeeded,
    required DateTime examDate,
  }) {
    final meetingDates = <DateTime>[];
    final dayIndices =
        frequency.getOptimalDayIndices(); // e.g., [1, 3, 5] for Mon/Wed/Fri

    var currentDate = startDate;
    var sessionsScheduled = 0;

    while (sessionsScheduled < totalSessionsNeeded &&
        currentDate.isBefore(examDate)) {
      // Skip weekends
      if (currentDate.weekday >= 1 && currentDate.weekday <= 5) {
        // Check if current day matches frequency pattern
        if (dayIndices.contains(currentDate.weekday)) {
          meetingDates.add(currentDate);
          sessionsScheduled++;
        }
      }

      // Move to next day
      currentDate = currentDate.add(const Duration(days: 1));
    }

    return meetingDates;
  }

  /// Helper: Generate lessons using intelligent scheduling
  Future<List<Map<String, dynamic>>> _generateIntelligentLessons({
    required List<DateTime> meetingDates,
    required ContentAnalysisResult contentAnalysis,
    required FrequencyRecommendation frequency,
    required TimePreference timePreference,
    required Map<String, dynamic> studyPlan,
    required Map<String, List<Map<String, dynamic>>> materials,
    required String userId,
    required String timetableId,
    String? courseId,
    required List<Exam> exams,
  }) async {
    final dailyLessons = <Map<String, dynamic>>[];

    // Distribute prerequisite topics across meeting dates
    final topics = contentAnalysis.prerequisiteChain;

    for (int i = 0; i < meetingDates.length && i < topics.length; i++) {
      final date = meetingDates[i];
      final topic = topics[i];

      // Determine session type based on position in sequence
      final sessionType = _determineSessionType(i, meetingDates.length);

      final lesson = {
        'date': date.toString().split(' ')[0],
        'dayNumber': i + 1,
        'weekday': _getWeekdayName(date),
        'dayType': 'study',
        'scheduledTime': timePreference.optimal.toString().split('.').last,
        'energyLevel': timePreference.energyLevel,
        'lessons': [
          {
            'id': '${timetableId}_lesson_${i + 1}',
            'topic': topic,
            'subject': exams.isNotEmpty ? exams.first.subject : 'Study',
            'duration': frequency.minutesPerSession,
            'type': sessionType,
            'sessionNumber': i + 1,
            'totalSessions': meetingDates.length,
            'goals': _generateLearningGoals(topic, sessionType),
            'activities': _generateActivities(topic, sessionType),
            'difficulty': _determineDifficulty(sessionType),
          }
        ],
        'totalHours': frequency.minutesPerSession / 60,
      };

      dailyLessons.add(lesson);
    }

    return dailyLessons;
  }

  /// Determine session type based on progression
  String _determineSessionType(int sessionIndex, int totalSessions) {
    final percentage = (sessionIndex / totalSessions);

    if (sessionIndex == 0) return 'introduction';
    if (percentage < 0.3) return 'foundation';
    if (percentage < 0.7) return 'deepDive';
    if (percentage < 0.9) return 'practice';
    return 'examPrep';
  }

  /// Generate learning goals based on topic and session type
  List<String> _generateLearningGoals(String topic, String sessionType) {
    switch (sessionType) {
      case 'introduction':
        return [
          'Understand the scope of $topic',
          'Preview key concepts and vocabulary',
          'Identify learning objectives'
        ];
      case 'foundation':
        return [
          'Master core principles of $topic',
          'Build prerequisite knowledge',
          'Practice fundamental examples'
        ];
      case 'deepDive':
        return [
          'Explore advanced concepts in $topic',
          'Apply knowledge to complex problems',
          'Develop deep understanding'
        ];
      case 'practice':
        return [
          'Apply $topic to real scenarios',
          'Complete practice problems',
          'Identify areas needing review'
        ];
      case 'examPrep':
        return [
          'Review key concepts from $topic',
          'Practice exam-style questions',
          'Build confidence and strategy'
        ];
      default:
        return ['Study $topic', 'Complete exercises', 'Review material'];
    }
  }

  /// Generate activities based on topic and session type
  List<String> _generateActivities(String topic, String sessionType) {
    switch (sessionType) {
      case 'introduction':
        return [
          'Read overview materials',
          'Watch introductory videos',
          'Create concept map'
        ];
      case 'foundation':
        return [
          'Study core concepts',
          'Work through examples',
          'Create summary notes'
        ];
      case 'deepDive':
        return [
          'Analyze complex problems',
          'Complete challenging exercises',
          'Discuss with peers'
        ];
      case 'practice':
        return [
          'Complete practice problems',
          'Review flashcards',
          'Take practice quiz'
        ];
      case 'examPrep':
        return [
          'Review all notes',
          'Complete mock exam',
          'Identify weak areas'
        ];
      default:
        return ['Study materials', 'Complete exercises', 'Review content'];
    }
  }

  /// Get weekday name from DateTime
  String _getWeekdayName(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return weekdays[date.weekday - 1];
  }

  /// Analyze exam schedule to determine priorities and time allocation
  Map<String, dynamic> _analyzeExamSchedule(
      List<Exam> exams, DateTime startDate) {
    // Sort exams by date
    final sortedExams = List<Exam>.from(exams)
      ..sort((a, b) {
        final aDate =
            a.startTime ?? DateTime.now().add(const Duration(days: 365));
        final bDate =
            b.startTime ?? DateTime.now().add(const Duration(days: 365));
        return aDate.compareTo(bDate);
      });

    final firstExam = sortedExams.first.startTime ??
        DateTime.now().add(const Duration(days: 30));
    final lastExam = sortedExams.last.startTime ??
        DateTime.now().add(const Duration(days: 60));

    final totalDays = firstExam.difference(startDate).inDays;

    return {
      'sortedExams': sortedExams,
      'firstExamDate': firstExam,
      'lastExamDate': lastExam,
      'totalDays': totalDays > 0 ? totalDays : 1,
      'averageDaysBetweenExams': sortedExams.length > 1
          ? lastExam.difference(firstExam).inDays ~/ (sortedExams.length - 1)
          : totalDays,
    };
  }

  /// Fetch uploaded study materials organized by subject
  Future<Map<String, List<Map<String, dynamic>>>> _fetchStudyMaterialsBySubject(
    String userId,
    List<Exam> exams,
  ) async {
    final materials = <String, List<Map<String, dynamic>>>{};

    for (final exam in exams) {
      final subject = exam.subject;

      try {
        // Query Firestore for uploaded documents for this subject
        final docs = await _firestore
            .collection('study_materials')
            .where('userId', isEqualTo: userId)
            .where('subject', isEqualTo: subject)
            .orderBy('uploadedAt', descending: true)
            .limit(5) // Latest 5 documents per subject
            .get();

        materials[subject] = docs.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'title': data['title'] ?? 'Untitled',
            'subject': data['subject'] ?? subject,
            'summary': data['summary'] ?? '',
            'topics': data['topics'] ?? [],
            'content': data['extractedText'] ?? '',
            'type': data['type'] ?? 'document',
            'uploadedAt': data['uploadedAt'],
          };
        }).toList();

        Logger.info(
            'Found ${materials[subject]!.length} materials for $subject');
      } catch (e) {
        Logger.error('Error fetching materials for $subject: $e');
        materials[subject] = [];
      }
    }

    return materials;
  }

  /// Generate optimal study plan using Algorithmic Generator
  ///
  /// UPGRADED: Now uses pure Dart algorithms instead of Claude AI.
  /// Benefits:
  /// - Instant generation (<10ms vs 5-15 seconds with AI)
  /// - Works offline (no API calls)
  /// - Zero API costs
  /// - Consistent, predictable results
  /// - No rate limiting or 404 errors
  ///
  /// Updated: January 2026 - Performance optimization
  Future<Map<String, dynamic>> _generateStudyPlan({
    required List<Exam> exams,
    required Map<String, dynamic> examAnalysis,
    required Map<String, List<Map<String, dynamic>>> materials,
    required int studyHoursPerDay,
    required DateTime startDate,
  }) async {
    Logger.info('⚡ Using AlgorithmicTimetableGenerator for instant scheduling');

    try {
      // Use algorithmic generator instead of Claude AI
      final studyPlan = AlgorithmicTimetableGenerator.generateStudyPlan(
        exams: exams,
        examAnalysis: examAnalysis,
        materials: materials,
        studyHoursPerDay: studyHoursPerDay,
        startDate: startDate,
      );

      Logger.info(
          '⚡ Study plan generated algorithmically in ${studyPlan['overview']?['generationTimeMs'] ?? 0}ms');
      return studyPlan;
    } catch (e, stackTrace) {
      Logger.error('Algorithmic generation failed: $e\n$stackTrace');

      // Fallback to simple plan
      final totalDays = examAnalysis['totalDays'] as int;
      return _generateFallbackStudyPlan(
          exams, totalDays, studyHoursPerDay, startDate);
    }
  }

  // ============================================================================
  // LEGACY CLAUDE AI CODE - KEPT FOR REFERENCE (NOT USED)
  // ============================================================================
  //
  // The following Claude AI prompt was previously used for timetable generation.
  // It has been replaced by AlgorithmicTimetableGenerator for better performance.
  //
  // To restore Claude AI generation (if needed), uncomment and use:
  // final response = await _claudeService.chat(prompt, systemPrompt: systemPrompt);
  //
  // Old system prompt:
  // '''You are an expert educational planner specializing in exam preparation.
  // Create personalized study plans that maximize retention and minimize stress.
  // CRITICAL: Only schedule Monday-Friday. Saturday=Exam, Sunday=Rest.'''
  //
  // ============================================================================

  /// Generate daily AI lessons based on study plan
  Future<List<Map<String, dynamic>>> _generateDailyLessons({
    required Map<String, dynamic> studyPlan,
    required Map<String, List<Map<String, dynamic>>> materials,
    required String userId,
    required String timetableId,
    String? courseId,
    List<Exam>? exams,
  }) async {
    final dailyLessons = <Map<String, dynamic>>[];
    final dailySchedule = studyPlan['dailySchedule'] as List<dynamic>? ?? [];

    Logger.info('Generating ${dailySchedule.length} daily lessons...');

    // Build subject-to-courseId mapping for multi-course timetables
    final subjectToCourseId = <String, String>{};
    if (exams != null) {
      for (final exam in exams) {
        if (exam.courseId != null) {
          subjectToCourseId[exam.subject] = exam.courseId!;
        }
      }
    }

    int lessonCount = 0;
    for (final day in dailySchedule) {
      final dayData = day as Map<String, dynamic>;
      final dayNumber = dayData['dayNumber'] as int;
      final subjects = dayData['subjects'] as List<dynamic>? ?? [];

      final lessonsForDay = <Map<String, dynamic>>[];

      for (final subjectSession in subjects) {
        final session = subjectSession as Map<String, dynamic>;
        final subject = session['subject'] as String;
        final topic = session['topic'] as String;
        final duration = session['duration'] as int? ?? 60;
        final sessionType = session['type'] as String? ?? 'learn';

        // Get relevant materials for context
        final relevantMaterials = materials[subject] ?? [];

        try {
          // ⚡ UPGRADED: Use algorithmic lesson generation instead of Claude AI
          // Benefits: Instant (<1ms), offline, $0 cost, no API failures
          final lessonId = '${timetableId}_day${dayNumber}_$lessonCount';
          final difficulty = _determineDifficulty(sessionType);

          // Generate lesson algorithmically (no AI needed)
          final lesson = _generateAlgorithmicLesson(
            subject: subject,
            topic: topic,
            duration: duration,
            difficulty: difficulty,
            sessionType: sessionType,
            goals: session['goals'] as List<dynamic>? ?? [],
          );

          lesson['id'] = lessonId;

          // Enhance lesson with material references
          lesson['materials'] = (lesson['materials'] as List<dynamic>? ?? [])
              .cast<String>()
            ..addAll(relevantMaterials.map((m) => m['title'] as String));

          lesson['uploadedContent'] = relevantMaterials
              .map((m) => {
                    'id': m['id'],
                    'title': m['title'],
                    'topics': m['topics'],
                  })
              .toList();

          lesson['sessionType'] = sessionType;
          lesson['scheduledDuration'] = duration;

          lessonsForDay.add(lesson);
          lessonCount++;

          Logger.info('Generated lesson $lessonCount: $subject - $topic');

          // AUTO-GENERATE FLASHCARDS FROM LESSON CONTENT
          // This is the critical integration point that enables seamless automation
          final lessonCourseId =
              subjectToCourseId[subject] ?? courseId ?? 'general';

          // Fire and forget - don't block lesson generation on flashcard creation
          _autoGenerateFlashcardsForLesson(
            userId: userId,
            courseId: lessonCourseId,
            timetableId: timetableId,
            dayNumber: dayNumber,
            lessonId: lessonId,
            lesson: lesson,
          ).catchError((error) {
            Logger.error(
                'Background flashcard generation failed for lesson $lessonId: $error');
            // Continue without blocking - flashcards are enhancement, not requirement
          });
        } catch (e) {
          Logger.error('Error generating lesson for $subject - $topic: $e');

          // Add fallback lesson
          lessonsForDay.add({
            'title': '$topic ($subject)',
            'subject': subject,
            'topic': topic,
            'duration': duration,
            'sessionType': sessionType,
            'error': 'Failed to generate detailed lesson',
            'fallback': true,
          });
        }

        // ⚡ No delay needed - algorithmic generation is instant
      }

      dailyLessons.add({
        'date': dayData['date'],
        'dayNumber': dayData['dayNumber'],
        'lessons': lessonsForDay,
        'totalHours': dayData['totalHours'],
        'examDay': dayData['examDay'] ?? false,
        'reviewDay': dayData['reviewDay'] ?? false,
      });
    }

    Logger.info('Successfully generated $lessonCount AI lessons');
    Logger.info('Auto-flashcard generation initiated for all lessons');
    return dailyLessons;
  }

  /// Determine difficulty level based on session type
  String _determineDifficulty(String sessionType) {
    switch (sessionType.toLowerCase()) {
      // New intelligent scheduling types
      case 'introduction':
        return 'beginner';
      case 'foundation':
        return 'intermediate';
      case 'deepdive':
        return 'advanced';
      case 'examprep':
        return 'mixed';
      // Old types (backward compatibility)
      case 'learn':
        return 'intermediate';
      case 'practice':
        return 'intermediate';
      case 'review':
        return 'easy';
      case 'advanced':
        return 'advanced';
      default:
        return 'intermediate';
    }
  }

  /// ⚡ Generate lesson content algorithmically (no AI needed)
  ///
  /// Replaces Claude AI for lesson generation with instant algorithms.
  /// Benefits:
  /// - Instant generation (<1ms vs 5-15 seconds with AI)
  /// - Works offline
  /// - Zero API costs
  /// - No API failures or rate limiting
  ///
  /// Updated: January 2026 - Performance optimization
  Map<String, dynamic> _generateAlgorithmicLesson({
    required String subject,
    required String topic,
    required int duration,
    required String difficulty,
    required String sessionType,
    required List<dynamic> goals,
  }) {
    Logger.info('⚡ Generating lesson algorithmically: $subject - $topic');

    // Calculate phase durations based on total duration
    final introMinutes = (duration * 0.15).round().clamp(5, 15);
    final mainMinutes = (duration * 0.60).round().clamp(20, 60);
    final practiceMinutes = (duration * 0.15).round().clamp(5, 15);
    final summaryMinutes = (duration * 0.10).round().clamp(3, 10);

    // Generate learning objectives based on session type
    final learningObjectives = _generateLearningObjectives(topic, sessionType);

    // Generate lesson phases
    final phases = [
      {
        'name': 'Introduction',
        'duration': introMinutes,
        'activities': [
          'Review previous concepts related to $topic',
          'Overview of today\'s learning objectives',
          'Quick warm-up exercise',
        ],
        'concepts': [
          {'term': topic, 'definition': 'Core concept for this lesson'},
        ],
      },
      {
        'name': 'Main Content',
        'duration': mainMinutes,
        'activities': _generateMainActivities(topic, sessionType),
        'teachingPoints': _generateTeachingPoints(topic, sessionType),
        'concepts': _generateConcepts(topic, difficulty),
      },
      {
        'name': 'Practice',
        'duration': practiceMinutes,
        'activities': [
          'Apply concepts through practice problems',
          'Self-assessment exercises',
          'Note areas for further review',
        ],
      },
      {
        'name': 'Summary',
        'duration': summaryMinutes,
        'activities': [
          'Recap key takeaways',
          'Preview next session',
          'Set personal study goals',
        ],
        'keyTakeaways': _generateKeyTakeaways(topic, sessionType),
      },
    ];

    return {
      'title': '$topic - ${_capitalizeSessionType(sessionType)} Session',
      'subject': subject,
      'topic': topic,
      'duration': duration,
      'difficulty': difficulty,
      'learningObjectives': learningObjectives,
      'phases': phases,
      'materials': <String>[],
      'generatedBy': 'AlgorithmicLessonGenerator',
      'algorithmic': true,
    };
  }

  /// Generate learning objectives based on topic and session type
  List<String> _generateLearningObjectives(String topic, String sessionType) {
    switch (sessionType.toLowerCase()) {
      case 'learn':
        return [
          'Understand the fundamental concepts of $topic',
          'Identify key terminology and definitions',
          'Recognize patterns and relationships',
          'Apply basic concepts to simple problems',
        ];
      case 'practice':
        return [
          'Apply $topic concepts to varied problems',
          'Develop problem-solving strategies',
          'Identify common mistakes and how to avoid them',
          'Build speed and accuracy',
        ];
      case 'review':
        return [
          'Consolidate understanding of $topic',
          'Connect $topic with related concepts',
          'Identify remaining knowledge gaps',
          'Prepare for assessment',
        ];
      default:
        return [
          'Master the key concepts of $topic',
          'Apply knowledge effectively',
        ];
    }
  }

  /// Generate main activities based on session type
  List<String> _generateMainActivities(String topic, String sessionType) {
    switch (sessionType.toLowerCase()) {
      case 'learn':
        return [
          'Read and annotate key material on $topic',
          'Watch explanatory content or diagrams',
          'Take structured notes using Cornell method',
          'Create concept maps linking ideas',
          'Discuss concepts in your own words',
        ];
      case 'practice':
        return [
          'Solve practice problems of increasing difficulty',
          'Work through example problems step-by-step',
          'Time yourself on problem sets',
          'Review and correct mistakes immediately',
          'Attempt challenging extension problems',
        ];
      case 'review':
        return [
          'Review notes and summaries from previous sessions',
          'Complete flashcard review session',
          'Take practice quiz on $topic',
          'Explain concepts without looking at notes',
          'Create summary sheet for quick reference',
        ];
      default:
        return [
          'Study core material on $topic',
          'Complete exercises',
          'Review and consolidate',
        ];
    }
  }

  /// Generate teaching points for the topic
  List<String> _generateTeachingPoints(String topic, String sessionType) {
    return [
      'Key definition: $topic refers to the fundamental concept being studied',
      'Important relationship: Connect $topic to related concepts',
      'Common application: How $topic is used in practice',
      'Typical mistake: What to avoid when working with $topic',
      'Pro tip: Expert strategy for mastering $topic',
    ];
  }

  /// Generate concepts with definitions
  List<Map<String, dynamic>> _generateConcepts(
      String topic, String difficulty) {
    final concepts = <Map<String, dynamic>>[
      {
        'term': topic,
        'definition': 'The primary concept for this lesson',
        'importance': 'high',
      },
      {
        'term': 'Key Principle',
        'definition': 'Fundamental rule or law related to $topic',
        'importance': 'high',
      },
      {
        'term': 'Application',
        'definition': 'Practical use of $topic in real scenarios',
        'importance': 'medium',
      },
    ];

    if (difficulty == 'advanced' || difficulty == 'intermediate') {
      concepts.add({
        'term': 'Advanced Concept',
        'definition': 'Complex aspect of $topic for deeper understanding',
        'importance': 'medium',
      });
    }

    return concepts;
  }

  /// Generate key takeaways for summary
  List<String> _generateKeyTakeaways(String topic, String sessionType) {
    return [
      'Core understanding of $topic established',
      'Key terminology and definitions learned',
      'Practice problems completed and reviewed',
      'Ready to apply concepts in next session',
      'Areas for additional review identified',
    ];
  }

  /// Capitalize session type for display
  String _capitalizeSessionType(String sessionType) {
    if (sessionType.isEmpty) return 'Study';
    return sessionType[0].toUpperCase() + sessionType.substring(1);
  }

  /// Auto-generate flashcards from lesson content
  ///
  /// Creates flashcards from lesson concepts and teaching points,
  /// linking them to the lesson and timetable day for seamless integration
  ///
  /// This enables the complete automation flow:
  /// Upload Materials → Generate Timetable → Create Lessons → Auto-Generate Flashcards
  Future<void> _autoGenerateFlashcardsForLesson({
    required String userId,
    required String courseId,
    required String timetableId,
    required int dayNumber,
    required String lessonId,
    required Map<String, dynamic> lesson,
  }) async {
    try {
      // Extract lesson content for flashcard generation
      final subject = lesson['subject'] as String? ?? 'General';
      final topic = lesson['topic'] as String? ?? lesson['title'] as String;
      final difficulty = lesson['difficulty'] as String? ?? 'medium';

      // Build comprehensive content from lesson structure
      final contentBuilder = StringBuffer();
      contentBuilder.writeln('Topic: $topic');
      contentBuilder.writeln();

      // Extract learning objectives
      final objectives = lesson['learningObjectives'] as List<dynamic>? ?? [];
      if (objectives.isNotEmpty) {
        contentBuilder.writeln('Learning Objectives:');
        for (final obj in objectives) {
          contentBuilder.writeln('- $obj');
        }
        contentBuilder.writeln();
      }

      // Extract concepts from lesson phases
      final phases = lesson['phases'] as List<dynamic>? ?? [];
      for (final phase in phases) {
        final phaseData = phase as Map<String, dynamic>;
        final concepts = phaseData['concepts'] as List<dynamic>? ?? [];
        final teachingPoints =
            phaseData['teachingPoints'] as List<dynamic>? ?? [];

        // Add concepts
        if (concepts.isNotEmpty) {
          contentBuilder.writeln('Key Concepts:');
          for (final concept in concepts) {
            if (concept is Map<String, dynamic>) {
              contentBuilder.writeln('• ${concept['name']}');
              contentBuilder.writeln('  ${concept['explanation']}');
              if (concept['example'] != null) {
                contentBuilder.writeln('  Example: ${concept['example']}');
              }
            }
          }
          contentBuilder.writeln();
        }

        // Add teaching points
        if (teachingPoints.isNotEmpty) {
          contentBuilder.writeln('Teaching Points:');
          for (final point in teachingPoints) {
            contentBuilder.writeln('- $point');
          }
          contentBuilder.writeln();
        }
      }

      // Extract key takeaways from summary phase
      final summaryPhase = phases.lastWhere(
        (p) => (p as Map<String, dynamic>)['name'] == 'Summary',
        orElse: () => <String, dynamic>{},
      ) as Map<String, dynamic>;

      final keyTakeaways = summaryPhase['keyTakeaways'] as List<dynamic>? ?? [];
      if (keyTakeaways.isNotEmpty) {
        contentBuilder.writeln('Key Takeaways:');
        for (final takeaway in keyTakeaways) {
          contentBuilder.writeln('• $takeaway');
        }
      }

      final lessonContent = contentBuilder.toString();

      // Skip if no substantial content
      if (lessonContent.length < 100) {
        Logger.info(
            'Skipping flashcard generation - insufficient lesson content');
        return;
      }

      // Calculate dynamic flashcard count based on lesson content length
      final wordCount = lessonContent.split(RegExp(r'\s+')).length;
      // ✅ FIXED: Smart flashcard count - 1 card per 20 words, minimum 10, max 50
      final dynamicCount = (wordCount / 20).ceil();
      final flashcardCount = dynamicCount.clamp(10, 50);

      // 🧠 Generate flashcards using Claude AI for HIGH QUALITY
      List<Map<String, dynamic>> flashcards;

      try {
        Logger.info(
            '🧠 Generating $flashcardCount flashcards with CLAUDE AI for lesson: $topic ($wordCount words)...');

        flashcards = await _claudeService.generateFlashcardsFromContent(
          content: lessonContent,
          title: topic,
          count: flashcardCount,
          difficulty: difficulty,
        );

        Logger.info(
            '✅ AI generated ${flashcards.length} high-quality flashcards');
      } catch (e) {
        // Fallback to algorithmic if AI fails
        Logger.warning(
            '⚠️ AI generation failed, falling back to algorithmic: $e');

        final flashcardGenerator = AlgorithmicFlashcardGenerator();
        flashcards = flashcardGenerator.generateFlashcardsFromContent(
          content: lessonContent,
          title: topic,
          count: flashcardCount,
          difficulty: difficulty,
        );
      }

      if (flashcards.isEmpty) {
        Logger.warning('No flashcards generated for lesson: $topic');
        return;
      }

      // Save flashcards to Firestore with proper linking
      final batch = _firestore.batch();
      int savedFlashcardCount = 0;

      for (final flashcard in flashcards) {
        // 🔥 FIX: Save to TOP-LEVEL collection: /flashcards/{cardId}
        // with userId field for querying (matches study_screen.dart expectations)
        final flashcardRef = _firestore.collection('flashcards').doc();

        batch.set(flashcardRef, {
          // Core flashcard data (LEARN-THEN-TEST format)
          'concept': flashcard['concept'],
          'conceptNotes': flashcard['conceptNotes'],
          'example': flashcard['example'],
          'question': flashcard['question'],
          'options': flashcard['options'],
          'correctAnswer': flashcard['correctAnswer'],
          'explanation': flashcard['explanation'],
          'difficulty': flashcard['difficulty'],

          // Linking metadata - connects to lesson and timetable
          'courseId': courseId,
          'subject': subject,
          'topic': topic,
          'lessonId': lessonId, // Links to specific lesson
          'timetableId': timetableId, // Links to timetable
          'timetableDay': dayNumber, // Links to specific day in timetable
          'autoGenerated': true, // Marks as system-generated
          'source': 'lesson_auto_generation', // Tracks generation source

          // Spaced repetition fields (SM-2 algorithm)
          'easeFactor': 2.5,
          'interval': 1,
          'repetitions': 0,
          'nextReviewDate': Timestamp.fromDate(DateTime.now()),
          'lastReviewDate': null,
          'reviewHistory': [],

          // Status tracking
          'status': 'new',
          'mastered': false,
          'timesReviewed': 0,
          'timesCorrect': 0,
          'timesIncorrect': 0,

          // Timestamps
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'userId': userId,
        });

        savedFlashcardCount++;
      }

      // Commit all flashcards in a single batch
      await batch.commit();

      Logger.info(
          'Successfully auto-generated $savedFlashcardCount flashcards for lesson: $topic');
    } catch (e, stackTrace) {
      Logger.error('Error auto-generating flashcards for lesson: $e');
      Logger.error('Stack trace: $stackTrace');
      // Don't rethrow - flashcard generation failure shouldn't break timetable creation
    }
  }

  /// Save timetable to Firestore
  Future<void> _saveTimetable(
      String userId, Map<String, dynamic> timetable) async {
    try {
      await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .add(timetable);

      Logger.info('Timetable saved to Firestore for user: $userId');
    } catch (e) {
      Logger.error('Error saving timetable: $e');
      rethrow;
    }
  }

  /// Fallback study plan if Claude generation fails
  /// RESPECTS: Monday-Friday only (no weekends)
  Map<String, dynamic> _generateFallbackStudyPlan(
    List<Exam> exams,
    int totalDays,
    int studyHoursPerDay,
    DateTime startDate,
  ) {
    Logger.info('Generating fallback study plan (weekdays only)');

    final dailySchedule = <Map<String, dynamic>>[];
    final hoursPerSubject = studyHoursPerDay / exams.length;

    // Get only study days (Monday-Friday) in the range
    final studyDays = WeeklyScheduleConfig.getStudyDaysInRange(
      startDate,
      startDate
          .add(Duration(days: totalDays + 14)), // Extra buffer for weekends
    ).take(totalDays).toList();

    int dayNumber = 0;
    for (final date in studyDays) {
      dayNumber++;

      // Skip if weekend (double-check)
      if (!WeeklyScheduleConfig.isStudyDay(date)) continue;

      final weekday = WeeklyScheduleConfig.getWeekdayName(date);
      final isFriday = date.weekday == DateTime.friday;

      final subjects = exams.map((exam) {
        return {
          'subject': exam.subject,
          'topic': exam.topics.isNotEmpty
              ? exam.topics[dayNumber % exam.topics.length]
              : 'General review',
          'duration': (hoursPerSubject * 60).round(),
          'type': isFriday
              ? 'review'
              : 'learn', // Friday = review for Saturday exam
          'goals': ['Study ${exam.subject}'],
        };
      }).toList();

      dailySchedule.add({
        'date': date.toString().split(' ')[0],
        'dayNumber': dayNumber,
        'weekday': weekday,
        'dayType': 'study',
        'subjects': subjects,
        'totalHours': studyHoursPerDay,
        'isFridayReview': isFriday,
      });
    }

    return {
      'overview': {
        'totalStudyHours': studyDays.length * studyHoursPerDay,
        'distribution': Map.fromEntries(exams.map((exam) => MapEntry(
              exam.subject,
              {
                'percentage': (100 / exams.length).round(),
                'hours': (totalDays * hoursPerSubject).round(),
                'priority': 'medium',
                'focus': 'Cover all topics',
              },
            ))),
      },
      'dailySchedule': dailySchedule,
      'fallback': true,
    };
  }

  /// Parse JSON with better error handling
  dynamic _parseJson(String jsonString) {
    try {
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      Logger.error('JSON parse error: $e');
      throw FormatException('Invalid JSON response from Claude');
    }
  }

  /// Generate timetable from uploaded documents (no exam dates needed)
  ///
  /// Creates a comprehensive study schedule based on document structure
  /// Generates study materials with images and questions for each lesson
  ///
  /// [userId] - Student's user ID
  /// [documents] - List of uploaded document IDs with structures
  /// [weeklyStudyHours] - Total hours available per week
  /// [startDate] - When to start the study plan
  /// [durationWeeks] - How many weeks to spread the content
  ///
  /// Returns timetable with generated study materials
  Future<Map<String, dynamic>> generateTimetableFromDocuments({
    required String userId,
    required List<String> documentIds,
    required int weeklyStudyHours,
    DateTime? startDate,
    int durationWeeks = 4,
  }) async {
    try {
      Logger.info('Generating timetable from documents for user: $userId');
      Logger.info(
          'Documents: ${documentIds.length}, Duration: $durationWeeks weeks');

      startDate ??= DateTime.now();
      final endDate = startDate.add(Duration(days: durationWeeks * 7));

      // Step 1: Fetch user's learning profile from onboarding
      final profile = await _fetchLearningProfile(userId);
      Logger.info('Fetched learning profile: ${profile['learningStyle']}');

      // Step 2: Fetch all documents with their structures
      final documents = await _fetchDocumentStructures(userId, documentIds);
      Logger.info('Fetched ${documents.length} documents with structures');

      // Step 3: Calculate total study hours needed
      final totalHoursNeeded = documents.fold<int>(
        0,
        (total, doc) =>
            total +
            ((doc['structure']?['estimatedStudyHours'] ?? 10) as num).toInt(),
      );
      Logger.info('Total estimated study hours: $totalHoursNeeded');

      // Step 4: Use Claude to generate optimal weekly schedule
      final weeklySchedule = await _generateWeeklySchedule(
        userId: userId,
        documents: documents,
        profile: profile,
        weeklyStudyHours: weeklyStudyHours,
        totalHoursNeeded: totalHoursNeeded,
        durationWeeks: durationWeeks,
        startDate: startDate,
      );

      // Step 5: Generate detailed study materials for each lesson
      final lessonsWithMaterials = await _generateStudyMaterials(
        userId: userId,
        weeklySchedule: weeklySchedule,
        documents: documents,
        profile: profile,
      );

      // Step 6: Save timetable to Firestore
      final timetableData = {
        'userId': userId,
        'title': 'AI Study Plan from Documents',
        'type': 'document_based',
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'durationWeeks': durationWeeks,
        'weeklyStudyHours': weeklyStudyHours,
        'totalHoursNeeded': totalHoursNeeded,
        'documents': documentIds,
        'createdAt': FieldValue.serverTimestamp(),
        'weeklySchedule': lessonsWithMaterials,
        'status': 'active',
      };

      await _saveTimetable(userId, timetableData);

      Logger.info(
          'Successfully generated timetable with ${lessonsWithMaterials.length} weeks of lessons');

      return {
        'success': true,
        'timetableId': timetableData['userId'],
        'totalWeeks': durationWeeks,
        'totalLessons': lessonsWithMaterials.fold<int>(
          0,
          (total, week) => total + (week['lessons'] as List).length,
        ),
        'schedule': lessonsWithMaterials,
      };
    } catch (e, stackTrace) {
      Logger.error('Error generating timetable from documents: $e');
      Logger.error('Stack trace: $stackTrace');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Fetch user's learning profile from onboarding
  Future<Map<String, dynamic>> _fetchLearningProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('learning_profile')
          .get();

      if (!doc.exists) {
        Logger.warning('No learning profile found, using defaults');
        return {
          'focusDuration': 60,
          'learningStyle': 'visual',
          'preferredStudyTime': 'evening',
          'academicLevel': 'undergraduate',
        };
      }

      return doc.data() ?? {};
    } catch (e) {
      Logger.error('Error fetching learning profile: $e');
      rethrow;
    }
  }

  /// Fetch document structures from Firestore
  Future<List<Map<String, dynamic>>> _fetchDocumentStructures(
    String userId,
    List<String> documentIds,
  ) async {
    try {
      final documents = <Map<String, dynamic>>[];

      for (final docId in documentIds) {
        final doc = await _firestore.collection('documents').doc(docId).get();

        if (doc.exists) {
          final data = doc.data()!;
          documents.add({
            'id': docId,
            'fileName': data['fileName'],
            'subjectName': data['subjectName'],
            'structure': data['structure'],
            'rawText': data['rawText'],
          });
        }
      }

      return documents;
    } catch (e) {
      Logger.error('Error fetching documents: $e');
      rethrow;
    }
  }

  /// Generate weekly schedule using Algorithmic Generator
  ///
  /// UPGRADED: Now uses pure Dart algorithms instead of Claude AI.
  /// Same benefits as study plan generation:
  /// - Instant generation (<10ms vs 5-15 seconds)
  /// - Works offline (no API calls)
  /// - Zero API costs
  ///
  /// Updated: January 2026 - Performance optimization
  Future<List<Map<String, dynamic>>> _generateWeeklySchedule({
    required String userId,
    required List<Map<String, dynamic>> documents,
    required Map<String, dynamic> profile,
    required int weeklyStudyHours,
    required int totalHoursNeeded,
    required int durationWeeks,
    required DateTime startDate,
  }) async {
    Logger.info('⚡ Using AlgorithmicTimetableGenerator for weekly schedule');

    try {
      // Use algorithmic generator instead of Claude AI
      final weeklySchedule =
          AlgorithmicTimetableGenerator.generateWeeklyScheduleFromDocuments(
        documents: documents,
        profile: profile,
        weeklyStudyHours: weeklyStudyHours,
        totalHoursNeeded: totalHoursNeeded,
        durationWeeks: durationWeeks,
        startDate: startDate,
      );

      Logger.info('⚡ Weekly schedule generated algorithmically');
      return weeklySchedule;
    } catch (e) {
      Logger.error('Algorithmic weekly schedule generation failed: $e');
      // Return fallback schedule
      return _generateFallbackWeeklySchedule(
        documents: documents,
        durationWeeks: durationWeeks,
        weeklyStudyHours: weeklyStudyHours,
        startDate: startDate,
      );
    }
  }

  // ============================================================================
  // LEGACY CLAUDE AI CODE - KEPT FOR REFERENCE (NOT USED)
  // ============================================================================
  //
  // The following Claude AI prompt was previously used for weekly schedule generation.
  // It has been replaced by AlgorithmicTimetableGenerator for better performance.
  //
  // Old prompt structure:
  // - Student profile (focus duration, learning style, academic level)
  // - Document summaries (chapters, topics, key concepts)
  // - Generated JSON with weekly lessons
  //
  // ============================================================================

  /// Generate study materials with images and questions for each lesson
  Future<List<Map<String, dynamic>>> _generateStudyMaterials({
    required String userId,
    required List<Map<String, dynamic>> weeklySchedule,
    required List<Map<String, dynamic>> documents,
    required Map<String, dynamic> profile,
  }) async {
    try {
      final weeksWithMaterials = <Map<String, dynamic>>[];
      int lessonCount = 0;

      for (final week in weeklySchedule) {
        final lessons = week['lessons'] as List;
        final lessonsWithMaterials = <Map<String, dynamic>>[];

        for (final lesson in lessons) {
          lessonCount++;
          Logger.info(
              'Generating materials for lesson $lessonCount: ${lesson['topicTitle']}');

          // Find relevant document content
          final docId = lesson['documentId'] as String;
          final document = documents.firstWhere((d) => d['id'] == docId);
          final relevantContent = _extractRelevantContent(
            document,
            lesson['chapterNumber'] as int?,
            lesson['topicTitle'] as String,
          );

          // Generate detailed lesson content using Claude
          final materials = await _generateLessonMaterials(
            userId: userId,
            lesson: lesson,
            content: relevantContent,
            learningStyle: profile['learningStyle'] as String,
          );

          // Add materials to lesson
          lessonsWithMaterials.add({
            ...lesson,
            'lessonId':
                'lesson_${DateTime.now().millisecondsSinceEpoch}_$lessonCount',
            'content': materials['content'],
            'keyPoints': materials['keyPoints'],
            'examples': materials['examples'],
            'imageUrl': materials['imageUrl'],
            'questions': materials['questions'],
            'createdAt': FieldValue.serverTimestamp(),
          });

          // Rate limiting
          await Future.delayed(const Duration(milliseconds: 800));
        }

        weeksWithMaterials.add({
          'weekNumber': week['weekNumber'],
          'startDate': week['startDate'],
          'lessons': lessonsWithMaterials,
        });
      }

      Logger.info('Successfully generated materials for $lessonCount lessons');
      return weeksWithMaterials;
    } catch (e) {
      Logger.error('Error generating study materials: $e');
      rethrow;
    }
  }

  /// Extract relevant content from document for specific chapter/topic
  String _extractRelevantContent(
    Map<String, dynamic> document,
    int? chapterNumber,
    String topicTitle,
  ) {
    try {
      final structure = document['structure'] as Map<String, dynamic>?;
      final rawText = document['rawText'] as String? ?? '';

      if (structure == null || rawText.isEmpty) {
        return '';
      }

      // Extract first 5000 characters for efficient AI processing
      // This provides sufficient context for lesson generation while
      // keeping API costs and response times manageable
      return rawText.substring(
          0, rawText.length > 5000 ? 5000 : rawText.length);
    } catch (e) {
      Logger.error('Error extracting content: $e');
      return '';
    }
  }

  /// Generate detailed lesson materials using Claude + Gemini
  Future<Map<String, dynamic>> _generateLessonMaterials({
    required String userId,
    required Map<String, dynamic> lesson,
    required String content,
    required String learningStyle,
  }) async {
    try {
      // Step 1: Generate content, key points, examples using Claude
      final prompt = """
Create detailed study materials for this lesson:

Topic: ${lesson['topicTitle']}
Chapter: ${lesson['chapterTitle']}
Subject: ${lesson['subject']}
Duration: ${lesson['duration']} minutes
Learning Style: $learningStyle
Key Concepts: ${json.encode(lesson['keyConcepts'])}

Source Content:
$content

Generate:
1. Content: 2-3 paragraphs explaining the topic clearly
2. KeyPoints: 5-7 bullet points of essential information
3. Examples: 2-3 practical examples to illustrate concepts
4. ImagePrompt: A detailed description for generating an educational diagram/illustration
5. Questions: 2-3 assessment questions (mix of multiple-choice, fill-in-blank, short answer)

Return ONLY valid JSON (no markdown):
{
  "content": "Detailed explanation paragraphs...",
  "keyPoints": ["point 1", "point 2", ...],
  "examples": ["example 1", "example 2", ...],
  "imagePrompt": "A detailed diagram showing...",
  "questions": [
    {
      "type": "multiple_choice",
      "question": "What is...?",
      "options": ["A", "B", "C", "D"],
      "correctAnswer": "A",
      "explanation": "Because..."
    },
    {
      "type": "fill_in_blank",
      "question": "The _____ is responsible for...",
      "correctAnswer": "nucleus",
      "explanation": "..."
    },
    {
      "type": "short_answer",
      "question": "Explain the process of...",
      "sampleAnswer": "The process involves...",
      "rubric": "Must mention X, Y, Z"
    }
  ]
}
""";

      final response = await _claudeService.chat(prompt);
      final materials = _parseJson(response) as Map<String, dynamic>;

      // Step 2: Generate educational image using Gemini Imagen
      // Uses image prompt from Claude to generate contextual visuals
      final imageUrl = await _generateEducationalImage(
        materials['imagePrompt'] as String,
        lesson['subject'] as String,
      );

      return {
        'content': materials['content'],
        'keyPoints': materials['keyPoints'],
        'examples': materials['examples'],
        'imageUrl': imageUrl,
        'questions': materials['questions'],
      };
    } catch (e) {
      Logger.error('Error generating lesson materials: $e');
      // Return basic materials as fallback
      return {
        'content':
            'Study ${lesson['topicTitle']} from ${lesson['chapterTitle']}',
        'keyPoints': lesson['keyConcepts'] ?? [],
        'examples': [],
        'imageUrl': null,
        'questions': [],
      };
    }
  }

  /// Generate educational image using Gemini Imagen 3
  Future<String?> _generateEducationalImage(
    String imagePrompt,
    String subject,
  ) async {
    try {
      Logger.info(
          'Generating educational image with Gemini Imagen 3: $imagePrompt');

      // Use GeminiService to generate image with Imagen 3
      final geminiService = GeminiService();
      final result = await geminiService.generateImage(
        prompt: imagePrompt,
        aspectRatio: ImageAspectRatio.square,
      );

      if (result.isSuccess &&
          result.data != null &&
          result.data!.images.isNotEmpty) {
        final imageData = result.data!.images.first;

        // Upload generated image to Firebase Storage
        final storageRef = FirebaseStorage.instance.ref().child(
              'timetable_images/${DateTime.now().millisecondsSinceEpoch}_${subject.toLowerCase().replaceAll(' ', '_')}.png',
            );

        await storageRef.putData(imageData.bytes);
        final imageUrl = await storageRef.getDownloadURL();

        Logger.info('Successfully generated and uploaded image: $imageUrl');
        return imageUrl;
      } else {
        Logger.error('Image generation failed: ${result.error}');
        return null;
      }
    } catch (e) {
      Logger.error('Error generating image: $e');
      return null;
    }
  }

  /// Fallback weekly schedule if Claude generation fails
  List<Map<String, dynamic>> _generateFallbackWeeklySchedule({
    required List<Map<String, dynamic>> documents,
    required int durationWeeks,
    required int weeklyStudyHours,
    required DateTime startDate,
  }) {
    Logger.info('Generating fallback weekly schedule');

    final weeks = <Map<String, dynamic>>[];
    final hoursPerWeek = weeklyStudyHours.toDouble();
    final sessionsPerWeek = (hoursPerWeek / 1.5).ceil(); // 1.5 hour sessions

    for (int weekNum = 1; weekNum <= durationWeeks; weekNum++) {
      final weekStart = startDate.add(Duration(days: (weekNum - 1) * 7));
      final lessons = <Map<String, dynamic>>[];

      // Distribute documents across weeks
      for (int i = 0; i < sessionsPerWeek && documents.isNotEmpty; i++) {
        final doc = documents[i % documents.length];
        final structure = doc['structure'] as Map<String, dynamic>?;
        final chapters = structure?['chapters'] as List? ?? [];

        if (chapters.isNotEmpty) {
          final chapter = chapters[0];
          final topics = chapter['topics'] as List? ?? [];
          final topic = topics.isNotEmpty ? topics[0] : null;

          lessons.add({
            'dayOfWeek': _getDayOfWeek(i),
            'date': weekStart.add(Duration(days: i)).toString().split(' ')[0],
            'subject': doc['subjectName'],
            'documentId': doc['id'],
            'chapterNumber': chapter['number'],
            'chapterTitle': chapter['title'],
            'topicTitle': topic?['title'] ?? 'Introduction',
            'subtopics': topic?['subtopics'] ?? [],
            'duration': 90,
            'sessionType': i % 4 == 3 ? 'review' : 'learn',
            'keyConcepts': structure?['keyConcepts'] ?? [],
            'learningGoals': ['Master ${topic?['title'] ?? 'concepts'}'],
          });
        }
      }

      weeks.add({
        'weekNumber': weekNum,
        'startDate': weekStart.toString().split(' ')[0],
        'lessons': lessons,
      });
    }

    return weeks;
  }

  /// Get day of week name from index
  String _getDayOfWeek(int index) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[index % 7];
  }

  /// Analyze flashcard performance and adapt timetable dynamically
  ///
  /// Adjusts future lessons based on student's mastery levels:
  /// - Reduces time on mastered topics (>90% success rate)
  /// - Adds extra review sessions for struggling topics (<60% success rate)
  /// - Reallocates saved time to weak areas
  Future<Map<String, dynamic>> adaptTimetableBasedOnPerformance({
    required String userId,
    required String timetableId,
  }) async {
    try {
      Logger.info(
          'Analyzing performance for timetable adaptation: $timetableId');

      // Step 1: Analyze topic-wise flashcard performance
      final performanceMap = await _analyzeTopicPerformance(userId);

      if (performanceMap.isEmpty) {
        Logger.warning('No performance data available for adaptation');
        return {
          'success': false,
          'message': 'Insufficient performance data',
        };
      }

      // Step 2: Identify adjustments needed
      final adjustments = <Map<String, dynamic>>[];

      for (final entry in performanceMap.entries) {
        final topic = entry.key;
        final perf = entry.value;
        final successRate = perf['successRate'] as double;

        if (successRate >= 0.90) {
          // MASTERED: Reduce time allocation
          adjustments.add({
            'topic': topic,
            'action': 'reduce',
            'reason':
                'High mastery (${(successRate * 100).toStringAsFixed(1)}%)',
            'timeSaved': 60, // minutes
            'priority': 'low',
          });
        } else if (successRate < 0.60) {
          // STRUGGLING: Add extra review sessions
          adjustments.add({
            'topic': topic,
            'action': 'expand',
            'reason':
                'Needs improvement (${(successRate * 100).toStringAsFixed(1)}%)',
            'timeAdded': 120, // minutes
            'priority': 'high',
          });
        }
      }

      if (adjustments.isEmpty) {
        Logger.info('No adjustments needed - all topics performing well');
        return {
          'success': true,
          'message': 'Timetable already optimized',
          'adjustments': [],
        };
      }

      // Step 3: Apply adjustments to timetable
      int lessonsReduced = 0;
      int lessonsAdded = 0;

      for (final adjustment in adjustments) {
        if (adjustment['action'] == 'reduce') {
          final result = await _reduceLessonsForTopic(
            userId: userId,
            timetableId: timetableId,
            topic: adjustment['topic'] as String,
            timeSaved: adjustment['timeSaved'] as int,
          );
          if (result) lessonsReduced++;
        } else if (adjustment['action'] == 'expand') {
          final result = await _addReviewSessionsForTopic(
            userId: userId,
            timetableId: timetableId,
            topic: adjustment['topic'] as String,
            timeAdded: adjustment['timeAdded'] as int,
          );
          if (result) lessonsAdded++;
        }
      }

      // Step 4: Send notification about changes
      await _notifyTimetableAdjustment(userId, adjustments);

      Logger.info(
          'Timetable adapted: $lessonsReduced reduced, $lessonsAdded added');

      return {
        'success': true,
        'message': 'Timetable adapted based on performance',
        'adjustments': adjustments,
        'lessonsReduced': lessonsReduced,
        'lessonsAdded': lessonsAdded,
      };
    } catch (e) {
      Logger.error('Error adapting timetable: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Analyze performance metrics for each topic from flashcard data
  Future<Map<String, Map<String, dynamic>>> _analyzeTopicPerformance(
    String userId,
  ) async {
    try {
      final performanceMap = <String, Map<String, dynamic>>{};

      // Get all flashcards for user
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      if (flashcardsSnapshot.docs.isEmpty) {
        return performanceMap;
      }

      // Group flashcards by topic
      final topicFlashcards = <String, List<Map<String, dynamic>>>{};

      for (final doc in flashcardsSnapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] as String? ?? 'Unknown';
        topicFlashcards.putIfAbsent(topic, () => []).add(data);
      }

      // Calculate metrics per topic
      for (final entry in topicFlashcards.entries) {
        final topic = entry.key;
        final cards = entry.value;

        if (cards.isEmpty) continue;

        int totalAttempts = 0;
        int totalCorrect = 0;

        for (final card in cards) {
          totalAttempts += (card['attempts'] as num?)?.toInt() ?? 0;
          totalCorrect += (card['correctAttempts'] as num?)?.toInt() ?? 0;
        }

        final successRate =
            totalAttempts > 0 ? (totalCorrect / totalAttempts) : 0.0;

        final avgAttempts = totalAttempts / cards.length;

        String masteryLevel;
        if (successRate >= 0.85) {
          masteryLevel = 'high';
        } else if (successRate >= 0.65) {
          masteryLevel = 'medium';
        } else {
          masteryLevel = 'low';
        }

        performanceMap[topic] = {
          'successRate': successRate,
          'averageAttempts': avgAttempts,
          'masteryLevel': masteryLevel,
          'cardsStudied': cards.length,
          'totalAttempts': totalAttempts,
          'totalCorrect': totalCorrect,
        };
      }

      return performanceMap;
    } catch (e) {
      Logger.error('Error analyzing topic performance: $e');
      return {};
    }
  }

  /// Reduce lesson time for mastered topics
  Future<bool> _reduceLessonsForTopic({
    required String userId,
    required String timetableId,
    required String topic,
    required int timeSaved,
  }) async {
    try {
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return false;

      final timetableData = timetableDoc.data()!;
      final weeklySchedule = List<Map<String, dynamic>>.from(
          (timetableData['weeklySchedule'] as List<dynamic>?)
                  ?.map((w) => w as Map<String, dynamic>) ??
              []);

      bool modified = false;

      // Find future lessons for this topic and mark some as optional/review
      for (var i = 0; i < weeklySchedule.length; i++) {
        final week = weeklySchedule[i];
        final lessons = List<Map<String, dynamic>>.from(
            (week['lessons'] as List<dynamic>?)
                    ?.map((l) => l as Map<String, dynamic>) ??
                []);

        for (var j = 0; j < lessons.length; j++) {
          final lesson = lessons[j];
          final lessonTopic = lesson['topicTitle'] as String?;
          final lessonDate = lesson['date'] as String?;

          // Only modify future lessons
          if (lessonTopic != null &&
              lessonTopic.contains(topic) &&
              lessonDate != null &&
              _isFutureDate(lessonDate)) {
            // Reduce duration or mark as optional
            lesson['duration'] = ((lesson['duration'] as int?) ?? 90) - 30;
            lesson['optional'] = true;
            lesson['adaptedReason'] = 'Mastered - reduced time allocation';
            lessons[j] = lesson;
            modified = true;
            Logger.info('Reduced lesson time for topic: $topic');
            break; // Only modify first matching lesson
          }
        }

        week['lessons'] = lessons;
        weeklySchedule[i] = week;
        if (modified) break;
      }

      if (modified) {
        await timetableDoc.reference.update({
          'weeklySchedule': weeklySchedule,
          'lastUpdated': FieldValue.serverTimestamp(),
          'adaptedAt': FieldValue.serverTimestamp(),
        });
        return true;
      }

      return false;
    } catch (e) {
      Logger.error('Error reducing lessons for topic $topic: $e');
      return false;
    }
  }

  /// Add extra review sessions for struggling topics
  Future<bool> _addReviewSessionsForTopic({
    required String userId,
    required String timetableId,
    required String topic,
    required int timeAdded,
  }) async {
    try {
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return false;

      final timetableData = timetableDoc.data()!;
      final weeklySchedule = List<Map<String, dynamic>>.from(
          (timetableData['weeklySchedule'] as List<dynamic>?)
                  ?.map((w) => w as Map<String, dynamic>) ??
              []);

      // Find the next available slot to add review session
      final now = DateTime.now();
      final reviewDate = now.add(Duration(days: 2));
      final reviewDateStr =
          '${reviewDate.year}-${reviewDate.month.toString().padLeft(2, '0')}-${reviewDate.day.toString().padLeft(2, '0')}';

      // Find the week containing the review date
      for (var i = 0; i < weeklySchedule.length; i++) {
        final week = weeklySchedule[i];
        final weekStart = week['weekStart'] as String?;
        final weekEnd = week['weekEnd'] as String?;

        if (weekStart != null &&
            weekEnd != null &&
            reviewDateStr.compareTo(weekStart) >= 0 &&
            reviewDateStr.compareTo(weekEnd) <= 0) {
          // Add review lesson to this week
          final lessons = List<Map<String, dynamic>>.from(
              (week['lessons'] as List<dynamic>?)
                      ?.map((l) => l as Map<String, dynamic>) ??
                  []);

          final reviewLessonId =
              'review_${DateTime.now().millisecondsSinceEpoch}_$topic';

          lessons.add({
            'lessonId': reviewLessonId,
            'date': reviewDateStr,
            'subject': topic,
            'topicTitle': '$topic (Extra Review)',
            'duration': timeAdded,
            'sessionType': 'intensive_review',
            'isReview': true,
            'adaptedReason': 'Added for performance improvement',
            'completed': false,
            'studyMaterials': {
              'content':
                  'Intensive review session focusing on weak areas in $topic',
              'focus': 'weak_spots',
            },
          });

          week['lessons'] = lessons;
          weeklySchedule[i] = week;

          await timetableDoc.reference.update({
            'weeklySchedule': weeklySchedule,
            'lastUpdated': FieldValue.serverTimestamp(),
            'adaptedAt': FieldValue.serverTimestamp(),
          });

          Logger.info(
              'Added review session for topic $topic on $reviewDateStr');
          return true;
        }
      }

      return false;
    } catch (e) {
      Logger.error('Error adding review sessions for topic $topic: $e');
      return false;
    }
  }

  /// Send notification about timetable adjustments
  Future<void> _notifyTimetableAdjustment(
    String userId,
    List<Map<String, dynamic>> adjustments,
  ) async {
    try {
      final notificationRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc();

      await notificationRef.set({
        'type': 'timetable_adapted',
        'title': 'Your Study Plan Has Been Optimized! 🎯',
        'message':
            'Based on your flashcard performance, we\'ve adjusted your timetable to focus on areas that need more attention.',
        'adjustments': adjustments,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      Logger.info('Sent timetable adjustment notification to user $userId');
    } catch (e) {
      Logger.error('Error sending notification: $e');
    }
  }

  /// Check if a date string is in the future
  bool _isFutureDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      return date.isAfter(today);
    } catch (e) {
      return false;
    }
  }

  /// NEW (CRITICAL #5): Detect conflicts with existing timetables
  /// Checks if proposed lessons overlap with existing study sessions
  Future<List<Map<String, dynamic>>> _detectTimetableConflicts({
    required String userId,
    required List<Map<String, dynamic>> dailyLessons,
    required int studyHoursPerDay,
  }) async {
    try {
      final conflicts = <Map<String, dynamic>>[];

      // Get all existing active timetables for this user
      final existingTimetablesSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('endDate', isGreaterThan: Timestamp.now())
          .get();

      if (existingTimetablesSnapshot.docs.isEmpty) {
        Logger.info('No existing timetables found - no conflicts');
        return conflicts;
      }

      Logger.info(
          'Checking conflicts with ${existingTimetablesSnapshot.docs.length} existing timetables');

      // Build a map of existing lessons by date
      final existingLessonsByDate = <String, Map<String, dynamic>>{};

      for (final timetableDoc in existingTimetablesSnapshot.docs) {
        final timetableData = timetableDoc.data();
        final existingLessons =
            timetableData['dailyLessons'] as List<dynamic>? ?? [];
        final courseName =
            timetableData['title'] as String? ?? 'Unknown Course';

        for (final dayData in existingLessons) {
          final dateStr = dayData['date'] as String?;
          if (dateStr == null) continue;

          final totalHours = (dayData['totalHours'] as num?)?.toDouble() ?? 0.0;
          final lessons = dayData['lessons'] as List<dynamic>? ?? [];

          existingLessonsByDate[dateStr] = {
            'courseName': courseName,
            'totalHours': totalHours,
            'lessonCount': lessons.length,
            'timetableId': timetableDoc.id,
          };
        }
      }

      // Check each proposed lesson for conflicts
      for (final proposedDay in dailyLessons) {
        final dateStr = proposedDay['date'] as String?;
        if (dateStr == null) continue;

        final proposedHours =
            (proposedDay['totalHours'] as num?)?.toDouble() ?? 0.0;

        if (existingLessonsByDate.containsKey(dateStr)) {
          final existing = existingLessonsByDate[dateStr]!;
          final existingHours = existing['totalHours'] as double;
          final totalDailyHours = existingHours + proposedHours;

          // Detect different types of conflicts
          String overlapType;
          if (totalDailyHours > studyHoursPerDay * 1.5) {
            overlapType = 'severe'; // 50% over limit
          } else if (totalDailyHours > studyHoursPerDay) {
            overlapType = 'moderate'; // Over limit but manageable
          } else {
            overlapType = 'minor'; // Under limit but both courses scheduled
          }

          conflicts.add({
            'date': dateStr,
            'existingCourse': existing['courseName'],
            'existingHours': existingHours,
            'existingLessons': existing['lessonCount'],
            'proposedHours': proposedHours,
            'totalHours': totalDailyHours,
            'studyHoursLimit': studyHoursPerDay,
            'overlapType': overlapType,
            'percentOverLimit':
                ((totalDailyHours - studyHoursPerDay) / studyHoursPerDay * 100)
                    .round(),
          });
        }
      }

      Logger.info('Detected ${conflicts.length} scheduling conflicts');
      return conflicts;
    } catch (e, stackTrace) {
      Logger.error('Error detecting timetable conflicts', null, e, stackTrace);
      return []; // Return empty list on error, don't block timetable creation
    }
  }

  /// NEW (CRITICAL #5): Log conflicts to Firestore for analytics
  Future<void> _logTimetableConflicts({
    required String userId,
    required String timetableId,
    required List<Map<String, dynamic>> conflicts,
  }) async {
    try {
      await _firestore.collection('timetable_conflicts').add({
        'userId': userId,
        'timetableId': timetableId,
        'conflictCount': conflicts.length,
        'conflicts': conflicts,
        'detectedAt': FieldValue.serverTimestamp(),
        'severity': _calculateConflictSeverity(conflicts),
      });

      Logger.info(
          '📊 Logged ${conflicts.length} timetable conflicts for analytics');
    } catch (e, stackTrace) {
      Logger.error('Failed to log timetable conflicts', null, e, stackTrace);
      // Don't throw - analytics logging is non-critical
    }
  }

  /// Calculate overall conflict severity
  String _calculateConflictSeverity(List<Map<String, dynamic>> conflicts) {
    if (conflicts.isEmpty) return 'none';

    final severeCount =
        conflicts.where((c) => c['overlapType'] == 'severe').length;
    final moderateCount =
        conflicts.where((c) => c['overlapType'] == 'moderate').length;

    if (severeCount > 5) return 'critical';
    if (severeCount > 0 || moderateCount > 10) return 'high';
    if (moderateCount > 0) return 'moderate';
    return 'low';
  }
}
