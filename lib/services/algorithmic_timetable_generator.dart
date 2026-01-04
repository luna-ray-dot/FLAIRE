import '../models/exam.dart';
import '../config/weekly_schedule_config.dart';
import '../utils/logger.dart';

/// Algorithmic Timetable Generator
///
/// Replaces Claude AI for timetable generation with pure Dart algorithms.
/// Benefits:
/// - Instant generation (<10ms vs 5-15 seconds with AI)
/// - Works offline
/// - Zero API costs
/// - Consistent, predictable results
/// - No rate limiting issues
///
/// Uses intelligent scheduling algorithms:
/// - Priority-based allocation (exams sooner = higher priority)
/// - Spaced repetition principles
/// - Topic distribution based on difficulty
/// - Friday review sessions for Saturday exams
///
/// Created: January 2026 - Performance optimization
class AlgorithmicTimetableGenerator {
  /// Generate optimal study plan using algorithms (no AI required)
  ///
  /// Produces the same JSON structure as Claude would, but instantly.
  static Map<String, dynamic> generateStudyPlan({
    required List<Exam> exams,
    required Map<String, dynamic> examAnalysis,
    required Map<String, List<Map<String, dynamic>>> materials,
    required int studyHoursPerDay,
    required DateTime startDate,
  }) {
    Logger.info('⚡ Algorithmic timetable generation started');
    final stopwatch = Stopwatch()..start();

    final sortedExams = examAnalysis['sortedExams'] as List<Exam>;
    final totalDays = examAnalysis['totalDays'] as int;
    final lastExamDate = examAnalysis['lastExamDate'] as DateTime;

    // Step 1: Calculate priority scores for each subject
    final priorities = _calculateSubjectPriorities(sortedExams, startDate);

    // Step 2: Calculate time distribution based on priorities
    final distribution = _calculateTimeDistribution(
      exams: sortedExams,
      priorities: priorities,
      totalDays: totalDays,
      studyHoursPerDay: studyHoursPerDay,
      materials: materials,
    );

    // Step 3: Generate weekly breakdown
    final weeklyBreakdown = _generateWeeklyBreakdown(
      exams: sortedExams,
      startDate: startDate,
      lastExamDate: lastExamDate,
    );

    // Step 4: Generate daily schedule (Monday-Friday only)
    final dailySchedule = _generateDailySchedule(
      exams: sortedExams,
      priorities: priorities,
      distribution: distribution,
      materials: materials,
      startDate: startDate,
      totalDays: totalDays,
      studyHoursPerDay: studyHoursPerDay,
    );

    // Step 5: Generate milestones
    final milestones = _generateMilestones(sortedExams, startDate);

    stopwatch.stop();
    Logger.info(
        '⚡ Algorithmic generation complete in ${stopwatch.elapsedMilliseconds}ms');
    Logger.info(
        '⚡ Generated ${dailySchedule.length} study days with ${_countTotalSessions(dailySchedule)} sessions');

    return {
      'overview': {
        'totalStudyHours': dailySchedule.length * studyHoursPerDay,
        'distribution': distribution,
        'generatedBy': 'AlgorithmicTimetableGenerator',
        'generationTimeMs': stopwatch.elapsedMilliseconds,
      },
      'weeklyBreakdown': weeklyBreakdown,
      'dailySchedule': dailySchedule,
      'milestones': milestones,
      'algorithmic': true,
    };
  }

  /// Calculate priority score for each subject based on exam dates
  ///
  /// Subjects with sooner exams get higher priority (more study time)
  /// Formula: priority = 1 / days_until_exam (normalized)
  static Map<String, double> _calculateSubjectPriorities(
    List<Exam> exams,
    DateTime startDate,
  ) {
    final priorities = <String, double>{};
    double totalPriority = 0;

    for (final exam in exams) {
      final daysUntilExam = exam.startTime != null
          ? exam.startTime!.difference(startDate).inDays.clamp(1, 365)
          : 30;

      // Inverse relationship: closer exam = higher priority
      // Add topic count as weight (more topics = more study needed)
      final topicWeight = (exam.topics.length / 5).clamp(0.5, 2.0);
      final rawPriority = (1 / daysUntilExam) * topicWeight * 100;

      priorities[exam.subject] = rawPriority;
      totalPriority += rawPriority;
    }

    // Normalize to percentages
    if (totalPriority > 0) {
      for (final subject in priorities.keys.toList()) {
        priorities[subject] = (priorities[subject]! / totalPriority) * 100;
      }
    }

    return priorities;
  }

  /// Calculate time distribution for each subject
  static Map<String, Map<String, dynamic>> _calculateTimeDistribution({
    required List<Exam> exams,
    required Map<String, double> priorities,
    required int totalDays,
    required int studyHoursPerDay,
    required Map<String, List<Map<String, dynamic>>> materials,
  }) {
    final distribution = <String, Map<String, dynamic>>{};
    final totalStudyHours = totalDays * studyHoursPerDay;

    for (final exam in exams) {
      final percentage = priorities[exam.subject] ?? (100 / exams.length);
      final hours = (totalStudyHours * percentage / 100).round();
      final materialCount = materials[exam.subject]?.length ?? 0;

      // Determine priority label
      String priorityLabel;
      if (percentage > 40) {
        priorityLabel = 'high';
      } else if (percentage > 25) {
        priorityLabel = 'medium';
      } else {
        priorityLabel = 'low';
      }

      // Generate focus description based on topics
      final focusAreas = exam.topics.take(3).join(', ');
      final focus = exam.topics.isNotEmpty
          ? 'Focus on: $focusAreas${exam.topics.length > 3 ? ' and ${exam.topics.length - 3} more topics' : ''}'
          : 'General comprehensive review';

      distribution[exam.subject] = {
        'percentage': percentage.round(),
        'hours': hours,
        'priority': priorityLabel,
        'focus': focus,
        'topicCount': exam.topics.length,
        'materialCount': materialCount,
        'daysUntilExam':
            exam.startTime?.difference(DateTime.now()).inDays ?? 30,
      };
    }

    return distribution;
  }

  /// Generate weekly breakdown of study plan
  static List<Map<String, dynamic>> _generateWeeklyBreakdown({
    required List<Exam> exams,
    required DateTime startDate,
    required DateTime lastExamDate,
  }) {
    final weeklyBreakdown = <Map<String, dynamic>>[];
    final totalWeeks =
        (lastExamDate.difference(startDate).inDays / 7).ceil().clamp(1, 52);

    for (int week = 1; week <= totalWeeks; week++) {
      final weekStart = startDate.add(Duration(days: (week - 1) * 7));
      final weekEnd = weekStart.add(const Duration(days: 6));

      // Find exams happening this week
      final examsThisWeek = exams.where((exam) {
        if (exam.startTime == null) return false;
        return exam.startTime!.isAfter(weekStart) &&
            exam.startTime!.isBefore(weekEnd.add(const Duration(days: 1)));
      }).toList();

      // Subjects to focus on this week
      final subjects = _getSubjectsForWeek(exams, weekStart, week, totalWeeks);

      // Determine focus based on week position
      String focus;
      if (week == 1) {
        focus = 'Foundation building - understand key concepts';
      } else if (week == totalWeeks) {
        focus = 'Final review and exam preparation';
      } else if (examsThisWeek.isNotEmpty) {
        focus =
            'Intensive review for upcoming exams: ${examsThisWeek.map((e) => e.subject).join(", ")}';
      } else {
        focus = 'Deep learning and practice problems';
      }

      // Generate goals for the week
      final goals = _generateWeeklyGoals(subjects, week, totalWeeks);

      weeklyBreakdown.add({
        'week': week,
        'startDate': weekStart.toString().split(' ')[0],
        'endDate': weekEnd.toString().split(' ')[0],
        'subjects': subjects,
        'focus': focus,
        'goals': goals,
        'saturdayExamSubjects': examsThisWeek.map((e) => e.subject).toList(),
        'hasExams': examsThisWeek.isNotEmpty,
      });
    }

    return weeklyBreakdown;
  }

  /// Get subjects to focus on for a specific week
  static List<String> _getSubjectsForWeek(
    List<Exam> exams,
    DateTime weekStart,
    int weekNumber,
    int totalWeeks,
  ) {
    // Calculate urgency for each subject this week
    final subjectUrgency = <String, int>{};

    for (final exam in exams) {
      final daysUntilExam = exam.startTime != null
          ? exam.startTime!.difference(weekStart).inDays
          : 30;

      // Higher urgency for closer exams
      subjectUrgency[exam.subject] = 100 - daysUntilExam.clamp(0, 100);
    }

    // Sort by urgency and return top subjects
    final sortedSubjects = subjectUrgency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedSubjects.take(3).map((e) => e.key).toList();
  }

  /// Generate goals for a week
  static List<String> _generateWeeklyGoals(
    List<String> subjects,
    int week,
    int totalWeeks,
  ) {
    final goals = <String>[];

    if (week == 1) {
      goals.add('Complete initial assessment of all subjects');
      goals.add('Set up study schedule and organize materials');
    } else if (week == totalWeeks) {
      goals.add('Complete all practice exams');
      goals.add('Review weak areas identified during study');
    }

    for (final subject in subjects.take(2)) {
      if (week < totalWeeks ~/ 2) {
        goals.add('Master foundational concepts in $subject');
      } else {
        goals.add('Practice advanced problems in $subject');
      }
    }

    goals.add('Review previous week\'s material using spaced repetition');

    return goals.take(4).toList();
  }

  /// Generate daily schedule (Monday-Friday only)
  static List<Map<String, dynamic>> _generateDailySchedule({
    required List<Exam> exams,
    required Map<String, double> priorities,
    required Map<String, Map<String, dynamic>> distribution,
    required Map<String, List<Map<String, dynamic>>> materials,
    required DateTime startDate,
    required int totalDays,
    required int studyHoursPerDay,
  }) {
    final dailySchedule = <Map<String, dynamic>>[];

    // Get only study days (Monday-Friday) in the range
    final studyDays = WeeklyScheduleConfig.getStudyDaysInRange(
      startDate,
      startDate.add(Duration(days: totalDays + 20)), // Buffer for weekends
    ).take(totalDays).toList();

    // Track topic progress for each subject
    final topicIndex = <String, int>{};
    for (final exam in exams) {
      topicIndex[exam.subject] = 0;
    }

    // Track accumulated study time per subject for balancing
    final accumulatedHours = <String, double>{};
    for (final exam in exams) {
      accumulatedHours[exam.subject] = 0;
    }

    int dayNumber = 0;
    for (final date in studyDays) {
      dayNumber++;

      // Skip if weekend (double-check)
      if (!WeeklyScheduleConfig.isStudyDay(date)) continue;

      final weekday = WeeklyScheduleConfig.getWeekdayName(date);
      final isFriday = date.weekday == DateTime.friday;

      // Generate sessions for this day
      final subjects = _generateDaySessions(
        exams: exams,
        priorities: priorities,
        distribution: distribution,
        materials: materials,
        topicIndex: topicIndex,
        accumulatedHours: accumulatedHours,
        date: date,
        studyHoursPerDay: studyHoursPerDay,
        isFriday: isFriday,
        dayNumber: dayNumber,
      );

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

    return dailySchedule;
  }

  /// Generate study sessions for a single day
  static List<Map<String, dynamic>> _generateDaySessions({
    required List<Exam> exams,
    required Map<String, double> priorities,
    required Map<String, Map<String, dynamic>> distribution,
    required Map<String, List<Map<String, dynamic>>> materials,
    required Map<String, int> topicIndex,
    required Map<String, double> accumulatedHours,
    required DateTime date,
    required int studyHoursPerDay,
    required bool isFriday,
    required int dayNumber,
  }) {
    final sessions = <Map<String, dynamic>>[];
    int remainingMinutes = studyHoursPerDay * 60;

    // Sort exams by priority for this day
    final sortedExams = List<Exam>.from(exams)
      ..sort((a, b) {
        final aPriority = priorities[a.subject] ?? 0;
        final bPriority = priorities[b.subject] ?? 0;
        return bPriority.compareTo(aPriority);
      });

    // Calculate how many subjects to cover today (2-3 typically)
    final subjectsToday = (exams.length).clamp(1, 3);

    for (int i = 0; i < subjectsToday && remainingMinutes >= 30; i++) {
      final exam = sortedExams[i % sortedExams.length];
      final subject = exam.subject;

      // Calculate session duration based on priority
      final percentage = priorities[subject] ?? (100 / exams.length);
      int sessionMinutes = ((percentage / 100) * studyHoursPerDay * 60).round();

      // Minimum 30 minutes, maximum 90 minutes per session
      sessionMinutes = sessionMinutes.clamp(30, 90);
      sessionMinutes = sessionMinutes.clamp(0, remainingMinutes);

      if (sessionMinutes < 30) continue;

      // Get current topic
      final currentTopicIdx = topicIndex[subject] ?? 0;
      final topic = exam.topics.isNotEmpty
          ? exam.topics[currentTopicIdx % exam.topics.length]
          : 'General study';

      // Determine session type based on day and progress
      String sessionType;
      if (isFriday) {
        sessionType = 'review';
      } else if (dayNumber <= 2) {
        sessionType = 'learn';
      } else if (dayNumber % 5 == 0) {
        sessionType = 'review';
      } else if (currentTopicIdx > 0 && currentTopicIdx % 3 == 0) {
        sessionType = 'practice';
      } else {
        sessionType = 'learn';
      }

      // Get material references
      final subjectMaterials = materials[subject] ?? [];
      final materialRefs =
          subjectMaterials.take(2).map((m) => m['title'] as String).toList();

      // Generate learning goals
      final goals = _generateSessionGoals(
        topic: topic,
        sessionType: sessionType,
        dayNumber: dayNumber,
      );

      sessions.add({
        'subject': subject,
        'topic': topic,
        'duration': sessionMinutes,
        'type': sessionType,
        'materials': materialRefs,
        'goals': goals,
      });

      // Update tracking
      remainingMinutes -= sessionMinutes;
      topicIndex[subject] = currentTopicIdx + 1;
      accumulatedHours[subject] =
          (accumulatedHours[subject] ?? 0) + (sessionMinutes / 60);
    }

    return sessions;
  }

  /// Generate learning goals for a session
  static List<String> _generateSessionGoals({
    required String topic,
    required String sessionType,
    required int dayNumber,
  }) {
    switch (sessionType) {
      case 'learn':
        return [
          'Understand core concepts of $topic',
          'Take notes on key definitions',
          'Complete initial exercises',
        ];
      case 'practice':
        return [
          'Solve practice problems on $topic',
          'Identify areas needing review',
          'Time yourself on problem-solving',
        ];
      case 'review':
        return [
          'Review notes on $topic',
          'Complete flashcard session',
          'Summarize key takeaways',
        ];
      default:
        return ['Study $topic thoroughly'];
    }
  }

  /// Generate milestones for the study plan
  static List<Map<String, dynamic>> _generateMilestones(
    List<Exam> exams,
    DateTime startDate,
  ) {
    final milestones = <Map<String, dynamic>>[];

    // Add exam dates as milestones
    for (final exam in exams) {
      if (exam.startTime != null) {
        // Add review milestone 1 day before exam
        final reviewDate = exam.startTime!.subtract(const Duration(days: 1));
        if (reviewDate.isAfter(startDate)) {
          milestones.add({
            'date': reviewDate.toString().split(' ')[0],
            'type': 'review',
            'subject': exam.subject,
            'description': 'Final review before ${exam.subject} exam',
          });
        }

        // Add exam milestone
        milestones.add({
          'date': exam.startTime!.toString().split(' ')[0],
          'type': 'exam',
          'subject': exam.subject,
          'description': '${exam.title} exam',
        });
      }
    }

    // Add weekly checkpoints
    final firstExam = exams
        .where((e) => e.startTime != null)
        .map((e) => e.startTime!)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    final weeks = (firstExam.difference(startDate).inDays / 7).floor();
    for (int week = 1; week < weeks; week++) {
      final checkpointDate = startDate.add(Duration(days: week * 7));
      milestones.add({
        'date': checkpointDate.toString().split(' ')[0],
        'type': 'checkpoint',
        'subject': 'All subjects',
        'description': 'Week $week progress check - review and adjust plan',
      });
    }

    // Sort by date
    milestones
        .sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

    return milestones;
  }

  /// Count total sessions in schedule
  static int _countTotalSessions(List<Map<String, dynamic>> schedule) {
    return schedule.fold<int>(
      0,
      (total, day) => total + ((day['subjects'] as List?)?.length ?? 0),
    );
  }

  // ============================================================================
  // DOCUMENT-BASED SCHEDULE GENERATION
  // ============================================================================

  /// Generate weekly schedule from uploaded documents (no exams needed)
  ///
  /// This replaces Claude AI for document-based timetable generation.
  /// Used by AITimetableService.generateTimetableFromDocuments()
  static List<Map<String, dynamic>> generateWeeklyScheduleFromDocuments({
    required List<Map<String, dynamic>> documents,
    required Map<String, dynamic> profile,
    required int weeklyStudyHours,
    required int totalHoursNeeded,
    required int durationWeeks,
    required DateTime startDate,
  }) {
    Logger.info(
        '⚡ Generating weekly schedule from ${documents.length} documents');
    final stopwatch = Stopwatch()..start();

    final weeks = <Map<String, dynamic>>[];
    final focusDuration = (profile['focusDuration'] as int?) ?? 60;

    // Step 1: Extract all chapters/topics from all documents
    final allLessons = _extractLessonsFromDocuments(documents);
    Logger.info('⚡ Extracted ${allLessons.length} lessons from documents');

    // Step 2: Distribute lessons across weeks
    // lessonsPerWeek helps pace content, dailyStudyMinutes determines session lengths
    final lessonsPerWeek = (allLessons.length / durationWeeks).ceil();
    Logger.info('⚡ Targeting ~$lessonsPerWeek lessons per week');

    int lessonIndex = 0;
    for (int weekNum = 1; weekNum <= durationWeeks; weekNum++) {
      final weekStart = startDate.add(Duration(days: (weekNum - 1) * 7));
      final weekLessons = <Map<String, dynamic>>[];

      // Generate lessons for each weekday (Monday-Friday)
      for (int dayOffset = 0;
          dayOffset < 5 && lessonIndex < allLessons.length;
          dayOffset++) {
        final dayDate = weekStart.add(Duration(days: dayOffset));

        // Skip weekends
        if (dayDate.weekday > 5) continue;

        final dayName = _getWeekdayName(dayDate);

        // Get lesson for this day
        if (lessonIndex < allLessons.length) {
          final lesson = allLessons[lessonIndex];

          // Determine session type based on week position
          String sessionType;
          if (weekNum == 1) {
            sessionType = 'learn';
          } else if (weekNum == durationWeeks) {
            sessionType = 'review';
          } else if (dayOffset == 4) {
            // Friday
            sessionType = 'review';
          } else {
            sessionType = lessonIndex % 3 == 2 ? 'practice' : 'learn';
          }

          weekLessons.add({
            'dayOfWeek': dayName,
            'date': dayDate.toString().split(' ')[0],
            'subject': lesson['subject'],
            'documentId': lesson['documentId'],
            'chapterNumber': lesson['chapterNumber'],
            'chapterTitle': lesson['chapterTitle'],
            'topicTitle': lesson['topicTitle'],
            'subtopics': lesson['subtopics'],
            'duration': focusDuration.clamp(30, 90),
            'sessionType': sessionType,
            'keyConcepts': lesson['keyConcepts'],
            'learningGoals': _generateLearningGoals(
              lesson['topicTitle'] as String,
              sessionType,
            ),
          });

          lessonIndex++;
        }
      }

      // Add a review lesson on Friday if not already included
      if (weekLessons.isNotEmpty && weekNum > 1) {
        final fridayDate = weekStart.add(const Duration(days: 4));
        final hasReview = weekLessons.any((l) => l['sessionType'] == 'review');

        if (!hasReview && lessonIndex < allLessons.length) {
          final reviewLesson = allLessons[0]; // Review first topic
          weekLessons.add({
            'dayOfWeek': 'Friday',
            'date': fridayDate.toString().split(' ')[0],
            'subject': reviewLesson['subject'],
            'documentId': reviewLesson['documentId'],
            'chapterNumber': reviewLesson['chapterNumber'],
            'chapterTitle': 'Weekly Review',
            'topicTitle': 'Review: Week $weekNum Topics',
            'subtopics': weekLessons.map((l) => l['topicTitle']).toList(),
            'duration': focusDuration,
            'sessionType': 'review',
            'keyConcepts': weekLessons
                .expand((l) => l['keyConcepts'] as List)
                .take(5)
                .toList(),
            'learningGoals': [
              'Review key concepts from this week',
              'Prepare for Saturday assessment'
            ],
          });
        }
      }

      weeks.add({
        'weekNumber': weekNum,
        'startDate': weekStart.toString().split(' ')[0],
        'lessons': weekLessons,
      });
    }

    stopwatch.stop();
    Logger.info(
        '⚡ Weekly schedule generated in ${stopwatch.elapsedMilliseconds}ms');
    Logger.info(
        '⚡ Created $durationWeeks weeks with ${weeks.fold<int>(0, (t, w) => t + ((w['lessons'] as List).length))} total lessons');

    return weeks;
  }

  /// Extract individual lessons from document structures
  static List<Map<String, dynamic>> _extractLessonsFromDocuments(
    List<Map<String, dynamic>> documents,
  ) {
    final lessons = <Map<String, dynamic>>[];

    for (final doc in documents) {
      final structure = doc['structure'] as Map<String, dynamic>?;
      final chapters = (structure?['chapters'] as List<dynamic>?) ?? [];
      final subject = doc['subjectName'] as String? ?? 'General';
      final docId = doc['id'] as String;

      for (final chapter in chapters) {
        final chapterMap = chapter as Map<String, dynamic>;
        final chapterNum = chapterMap['number'] ?? lessons.length + 1;
        final chapterTitle =
            chapterMap['title'] as String? ?? 'Chapter $chapterNum';
        final topics = (chapterMap['topics'] as List<dynamic>?) ?? [];

        if (topics.isEmpty) {
          // No topics - create one lesson for the chapter
          lessons.add({
            'subject': subject,
            'documentId': docId,
            'chapterNumber': chapterNum,
            'chapterTitle': chapterTitle,
            'topicTitle': chapterTitle,
            'subtopics': [],
            'keyConcepts': structure?['keyConcepts'] ?? [],
          });
        } else {
          // Create lesson for each topic
          for (final topic in topics) {
            final topicMap = topic as Map<String, dynamic>;
            lessons.add({
              'subject': subject,
              'documentId': docId,
              'chapterNumber': chapterNum,
              'chapterTitle': chapterTitle,
              'topicTitle': topicMap['title'] as String? ?? 'Topic',
              'subtopics':
                  (topicMap['subtopics'] as List<dynamic>?)?.cast<String>() ??
                      [],
              'keyConcepts':
                  (topicMap['keyConcepts'] as List<dynamic>?)?.cast<String>() ??
                      structure?['keyConcepts'] ??
                      [],
            });
          }
        }
      }
    }

    return lessons;
  }

  /// Generate learning goals based on topic and session type
  static List<String> _generateLearningGoals(String topic, String sessionType) {
    switch (sessionType) {
      case 'learn':
        return [
          'Understand the fundamentals of $topic',
          'Identify key concepts and definitions',
          'Create notes for future reference',
        ];
      case 'practice':
        return [
          'Apply concepts from $topic to problems',
          'Complete practice exercises',
          'Identify areas needing more study',
        ];
      case 'review':
        return [
          'Review and consolidate $topic knowledge',
          'Complete flashcard review session',
          'Prepare for upcoming assessment',
        ];
      default:
        return ['Study $topic thoroughly'];
    }
  }

  /// Get weekday name from date
  static String _getWeekdayName(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[date.weekday - 1];
  }

  // ============================================================================
  // TIMETABLE ADAPTATION (Performance-Based)
  // ============================================================================

  /// Analyze performance and suggest timetable adjustments
  ///
  /// This replaces Claude AI for performance analysis.
  /// Returns adjustments to make to the study plan.
  static Map<String, dynamic> analyzePerformanceForAdaptation({
    required List<Map<String, dynamic>> flashcardPerformance,
    required Map<String, dynamic> currentTimetable,
  }) {
    Logger.info('⚡ Analyzing performance for timetable adaptation');

    // Calculate per-subject performance
    final subjectStats = <String, Map<String, dynamic>>{};

    for (final card in flashcardPerformance) {
      final subject = card['subject'] as String? ?? 'Unknown';
      final isCorrect = card['lastResult'] as bool? ?? false;
      final difficulty = card['difficulty'] as String? ?? 'medium';

      subjectStats.putIfAbsent(
          subject,
          () => {
                'correct': 0,
                'total': 0,
                'hardCount': 0,
                'easyCount': 0,
              });

      subjectStats[subject]!['total'] =
          (subjectStats[subject]!['total'] as int) + 1;
      if (isCorrect) {
        subjectStats[subject]!['correct'] =
            (subjectStats[subject]!['correct'] as int) + 1;
      }
      if (difficulty == 'hard') {
        subjectStats[subject]!['hardCount'] =
            (subjectStats[subject]!['hardCount'] as int) + 1;
      } else if (difficulty == 'easy') {
        subjectStats[subject]!['easyCount'] =
            (subjectStats[subject]!['easyCount'] as int) + 1;
      }
    }

    // Generate adjustments
    final adjustments = <Map<String, dynamic>>[];

    for (final entry in subjectStats.entries) {
      final subject = entry.key;
      final stats = entry.value;
      final total = stats['total'] as int;
      final correct = stats['correct'] as int;
      final accuracy = total > 0 ? (correct / total * 100) : 0.0;

      if (accuracy < 60) {
        // Struggling subject - increase study time
        adjustments.add({
          'type': 'increase_time',
          'subject': subject,
          'reason': 'Accuracy below 60% ($accuracy%)',
          'suggestedChange': '+30 minutes daily',
          'priority': 'high',
        });
      } else if (accuracy > 90 && total >= 10) {
        // Mastered subject - can reduce time
        adjustments.add({
          'type': 'reduce_time',
          'subject': subject,
          'reason': 'Mastery demonstrated ($accuracy% accuracy)',
          'suggestedChange': '-15 minutes daily',
          'priority': 'low',
        });
      }
    }

    return {
      'subjectStats': subjectStats,
      'adjustments': adjustments,
      'needsAdaptation': adjustments.isNotEmpty,
      'summary': adjustments.isEmpty
          ? 'Timetable is well-balanced based on current performance'
          : 'Found ${adjustments.length} suggested adjustments',
    };
  }
}
