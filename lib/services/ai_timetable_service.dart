import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/exam.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'document_service.dart';
import 'gemini_service.dart';

/// AI Timetable Service - Connects Exams → Timetable → AI Daily Lessons
///
/// This service orchestrates the complete workflow:
/// 1. User uploads exam schedule
/// 2. System analyzes uploaded study materials
/// 3. Claude generates personalized daily lesson plans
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

      // Step 4: Generate daily lessons using Claude
      final dailyLessons = await _generateDailyLessons(
        studyPlan: studyPlan,
        materials: materials,
        userId: userId,
      );

      // Step 5: Create and save timetable document
      final timetable = {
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
                })
            .toList(),
        'studyPlan': studyPlan,
        'dailyLessons': dailyLessons,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'generatedBy': 'Claude Sonnet 4.5',
      };

      // Save to Firestore
      await _saveTimetable(userId, timetable);

      Logger.info(
          'AI timetable generated successfully with ${dailyLessons.length} daily lessons');
      return timetable;
    } catch (e, stackTrace) {
      Logger.error('Error generating AI timetable: $e\n$stackTrace');
      rethrow;
    }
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

  /// Generate optimal study plan using Claude AI
  Future<Map<String, dynamic>> _generateStudyPlan({
    required List<Exam> exams,
    required Map<String, dynamic> examAnalysis,
    required Map<String, List<Map<String, dynamic>>> materials,
    required int studyHoursPerDay,
    required DateTime startDate,
  }) async {
    final sortedExams = examAnalysis['sortedExams'] as List<Exam>;
    final totalDays = examAnalysis['totalDays'] as int;

    // Build context for Claude
    final examContext = sortedExams.map((exam) {
      final daysUntilExam = exam.startTime != null
          ? exam.startTime!.difference(startDate).inDays
          : 30;

      return '''
Subject: ${exam.subject}
Title: ${exam.title}
Date: ${exam.startTime?.toString().split(' ')[0] ?? 'TBD'}
Days until exam: $daysUntilExam
Topics: ${exam.topics.join(', ')}
Total points: ${exam.totalPoints}
Passing score: ${exam.passingScore}%
Available materials: ${materials[exam.subject]?.length ?? 0} documents
''';
    }).join('\n---\n');

    final systemPrompt =
        '''You are an expert educational planner specializing in exam preparation strategies.
Create personalized study plans that maximize retention and minimize stress.
Always respond with valid JSON only, no additional text.''';

    final prompt = '''Create an optimal study plan for these exams:

$examContext

Available study time: $studyHoursPerDay hours/day
Study period: $totalDays days
Start date: ${startDate.toString().split(' ')[0]}

Generate a study plan that:
1. Prioritizes subjects based on exam dates (earlier exams get more early focus)
2. Allocates more time to subjects with more topics
3. Includes review sessions before each exam
4. Balances study load to avoid burnout
5. Uses spaced repetition principles

Respond with this JSON structure:

{
  "overview": {
    "totalStudyHours": 0,
    "distribution": {
      "Subject Name": {
        "percentage": 30,
        "hours": 0,
        "priority": "high|medium|low",
        "focus": "Brief description of focus areas"
      }
    }
  },
  "weeklyBreakdown": [
    {
      "week": 1,
      "startDate": "YYYY-MM-DD",
      "subjects": ["Subject 1", "Subject 2"],
      "focus": "What to focus on this week",
      "goals": ["Goal 1", "Goal 2"]
    }
  ],
  "dailySchedule": [
    {
      "date": "YYYY-MM-DD",
      "dayNumber": 1,
      "subjects": [
        {
          "subject": "Subject Name",
          "topic": "Specific topic to study",
          "duration": 60,
          "type": "learn|practice|review",
          "materials": ["Material references"],
          "goals": ["What to achieve"]
        }
      ],
      "totalHours": 0,
      "examDay": false,
      "reviewDay": false
    }
  ],
  "milestones": [
    {
      "date": "YYYY-MM-DD",
      "type": "review|exam|checkpoint",
      "subject": "Subject Name",
      "description": "What happens on this day"
    }
  ]
}

Make it realistic, achievable, and optimized for exam success.
Respond with ONLY the JSON object.''';

    final response = await _claudeService.chat(
      prompt,
      systemPrompt: systemPrompt,
      temperature: 0.4, // Lower temperature for more structured output
      maxTokens: 8192, // Large response for detailed plan
    );

    // Parse JSON response
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonString = response.substring(jsonStart, jsonEnd);
      return Map<String, dynamic>.from(
        _parseJson(jsonString),
      );
    } catch (e) {
      Logger.error('Error parsing study plan JSON: $e');
      Logger.error('Response: $response');

      // Return fallback plan
      return _generateFallbackStudyPlan(
          exams, totalDays, studyHoursPerDay, startDate);
    }
  }

  /// Generate daily AI lessons based on study plan
  Future<List<Map<String, dynamic>>> _generateDailyLessons({
    required Map<String, dynamic> studyPlan,
    required Map<String, List<Map<String, dynamic>>> materials,
    required String userId,
  }) async {
    final dailyLessons = <Map<String, dynamic>>[];
    final dailySchedule = studyPlan['dailySchedule'] as List<dynamic>? ?? [];

    Logger.info('Generating ${dailySchedule.length} daily lessons...');

    int lessonCount = 0;
    for (final day in dailySchedule) {
      final dayData = day as Map<String, dynamic>;
      final subjects = dayData['subjects'] as List<dynamic>? ?? [];

      final lessonsForDay = <Map<String, dynamic>>[];

      for (final subjectSession in subjects) {
        final session = subjectSession as Map<String, dynamic>;
        final subject = session['subject'] as String;
        final topic = session['topic'] as String;
        final duration = session['duration'] as int? ?? 60;
        final sessionType = session['type'] as String? ?? 'learn';

        // Get relevant materials for context (used for future enhancement)
        final relevantMaterials = materials[subject] ?? [];

        try {
          // Generate lesson using Claude
          final lesson = await _claudeService.generateDailyLesson(
            subject: subject,
            topic: topic,
            durationMinutes: duration,
            difficulty: _determineDifficulty(sessionType),
          );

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

        // Rate limiting: small delay between requests
        await Future.delayed(const Duration(milliseconds: 500));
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
    return dailyLessons;
  }

  /// Determine difficulty level based on session type
  String _determineDifficulty(String sessionType) {
    switch (sessionType.toLowerCase()) {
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
  Map<String, dynamic> _generateFallbackStudyPlan(
    List<Exam> exams,
    int totalDays,
    int studyHoursPerDay,
    DateTime startDate,
  ) {
    Logger.info('Generating fallback study plan');

    final dailySchedule = <Map<String, dynamic>>[];
    final hoursPerSubject = studyHoursPerDay / exams.length;

    for (int day = 0; day < totalDays; day++) {
      final date = startDate.add(Duration(days: day));
      final subjects = exams
          .map((exam) => {
                'subject': exam.subject,
                'topic': exam.topics.isNotEmpty
                    ? exam.topics[day % exam.topics.length]
                    : 'General review',
                'duration': (hoursPerSubject * 60).round(),
                'type': day % 7 == 6 ? 'review' : 'learn',
                'goals': ['Study ${exam.subject}'],
              })
          .toList();

      dailySchedule.add({
        'date': date.toString().split(' ')[0],
        'dayNumber': day + 1,
        'subjects': subjects,
        'totalHours': studyHoursPerDay,
        'examDay': false,
        'reviewDay': day % 7 == 6,
      });
    }

    return {
      'overview': {
        'totalStudyHours': totalDays * studyHoursPerDay,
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

  /// Generate weekly schedule using Claude AI
  Future<List<Map<String, dynamic>>> _generateWeeklySchedule({
    required String userId,
    required List<Map<String, dynamic>> documents,
    required Map<String, dynamic> profile,
    required int weeklyStudyHours,
    required int totalHoursNeeded,
    required int durationWeeks,
    required DateTime startDate,
  }) async {
    try {
      // Prepare document summaries for Claude
      final docSummaries = documents.map((doc) {
        final structure = doc['structure'] as Map<String, dynamic>?;
        return {
          'fileName': doc['fileName'],
          'subject': doc['subjectName'],
          'documentType': structure?['documentType'] ?? 'unknown',
          'chapters': (structure?['chapters'] as List?)
                  ?.map((ch) => {
                        'number': ch['number'],
                        'title': ch['title'],
                        'topics': (ch['topics'] as List?)
                                ?.map((t) => t['title'])
                                .toList() ??
                            [],
                      })
                  .toList() ??
              [],
          'keyConcepts': structure?['keyConcepts'] ?? [],
          'estimatedHours': structure?['estimatedStudyHours'] ?? 10,
        };
      }).toList();

      final prompt = """
You are an expert educational planner. Create a $durationWeeks-week study schedule based on these uploaded documents.

Student Profile:
- Focus Duration: ${profile['focusDuration']} minutes
- Learning Style: ${profile['learningStyle']}
- Preferred Study Time: ${profile['preferredStudyTime']}
- Academic Level: ${profile['academicLevel']}

Available Time:
- Weekly Study Hours: $weeklyStudyHours hours
- Total Weeks: $durationWeeks
- Total Content Hours: $totalHoursNeeded hours

Documents:
${json.encode(docSummaries)}

Create a weekly schedule that:
1. Distributes chapters/topics across $durationWeeks weeks
2. Respects the focus duration (${profile['focusDuration']} min sessions)
3. Balances subjects evenly
4. Includes review sessions every week
5. Builds complexity progressively

Return ONLY valid JSON (no markdown):
{
  "weeks": [
    {
      "weekNumber": 1,
      "startDate": "YYYY-MM-DD",
      "lessons": [
        {
          "dayOfWeek": "Monday",
          "date": "YYYY-MM-DD",
          "subject": "Biology",
          "documentId": "...",
          "chapterNumber": 1,
          "chapterTitle": "Introduction",
          "topicTitle": "Cell Structure",
          "subtopics": ["Cell Membrane", "Cytoplasm"],
          "duration": 60,
          "sessionType": "learn",
          "keyConcepts": ["cells", "organelles"],
          "learningGoals": ["Understand cell structure", "Identify organelles"]
        }
      ]
    }
  ]
}
""";

      final response = await _claudeService.chat(prompt);
      final schedule = _parseJson(response) as Map<String, dynamic>;

      // Convert weeks array to proper format with dates
      final weeks = (schedule['weeks'] as List).map((week) {
        final weekNum = week['weekNumber'] as int;
        final weekStart = startDate.add(Duration(days: (weekNum - 1) * 7));

        return {
          'weekNumber': weekNum,
          'startDate': weekStart.toString().split(' ')[0],
          'lessons': week['lessons'],
        };
      }).toList();

      return weeks;
    } catch (e) {
      Logger.error('Error generating weekly schedule: $e');
      // Return fallback schedule
      return _generateFallbackWeeklySchedule(
        documents: documents,
        durationWeeks: durationWeeks,
        weeklyStudyHours: weeklyStudyHours,
        startDate: startDate,
      );
    }
  }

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

      // For now, return a reasonable excerpt (first 5000 chars)
      // In production, could use more sophisticated content extraction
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

      // Step 2: Generate educational image using Gemini (placeholder for now)
      // In production: Use Gemini Imagen 3 API to generate image from imagePrompt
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
}
