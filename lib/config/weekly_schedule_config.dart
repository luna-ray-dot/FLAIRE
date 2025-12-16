/// Weekly Schedule Configuration
///
/// Defines the structure of the study week:
/// - **Monday-Friday**: Study/Lesson days (no exams)
/// - **Saturday**: Exam day (weekly assessments for each subject)
/// - **Sunday**: Free day (no study, no exams - rest and recovery)
///
/// This configuration ensures consistent scheduling across:
/// - Timetable generation (AITimetableService)
/// - Exam scheduling (ExamGenerationService)
/// - Daily lesson planning
/// - Flashcard queue management
library;

import 'package:flutter/foundation.dart';

/// Days of the week enum with utilities
enum StudyDayType {
  /// Regular study/lesson day (Monday-Friday)
  study,

  /// Exam day with scheduled assessments (Saturday)
  exam,

  /// Free day - no study or exams (Sunday)
  free,
}

/// Weekly schedule configuration singleton
class WeeklyScheduleConfig {
  WeeklyScheduleConfig._();

  static final WeeklyScheduleConfig _instance = WeeklyScheduleConfig._();
  static WeeklyScheduleConfig get instance => _instance;

  // =========================================================================
  // CORE SCHEDULE RULES
  // =========================================================================

  /// Days that are study days (lessons, flashcards, practice)
  static const List<int> studyDays = [
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  /// Day for weekly exams (Saturday = 6)
  static const int examDay = DateTime.saturday;

  /// Free day with no activities (Sunday = 7)
  static const int freeDay = DateTime.sunday;

  // =========================================================================
  // EXAM SESSION CONFIGURATION
  // =========================================================================

  /// Time when Saturday exams begin (10:30 AM)
  static const int examStartHour = 10;
  static const int examStartMinute = 30;

  /// Duration of each exam session in minutes (90 minutes = 1h 30m)
  static const int examDurationMinutes = 90;

  /// Break between exam sessions in minutes (optional, can be 0 for back-to-back)
  static const int breakBetweenExamsMinutes = 0;

  /// Maximum number of exams per Saturday (safety limit)
  static const int maxExamsPerSaturday = 6;

  // =========================================================================
  // HELPER METHODS
  // =========================================================================

  /// Get the type of day for a given DateTime
  static StudyDayType getDayType(DateTime date) {
    final weekday = date.weekday;
    if (studyDays.contains(weekday)) {
      return StudyDayType.study;
    } else if (weekday == examDay) {
      return StudyDayType.exam;
    } else {
      return StudyDayType.free;
    }
  }

  /// Check if a date is a study day (Monday-Friday)
  static bool isStudyDay(DateTime date) {
    return studyDays.contains(date.weekday);
  }

  /// Check if a date is exam day (Saturday)
  static bool isExamDay(DateTime date) {
    return date.weekday == examDay;
  }

  /// Check if a date is a free day (Sunday)
  static bool isFreeDay(DateTime date) {
    return date.weekday == freeDay;
  }

  /// Get the next Saturday (exam day) from a given date
  static DateTime getNextSaturday(DateTime fromDate) {
    int daysUntilSaturday = (examDay - fromDate.weekday) % 7;
    if (daysUntilSaturday == 0 && fromDate.hour >= examStartHour) {
      // If it's already Saturday and past exam start, get next Saturday
      daysUntilSaturday = 7;
    }
    return DateTime(
      fromDate.year,
      fromDate.month,
      fromDate.day + daysUntilSaturday,
      examStartHour,
      examStartMinute,
    );
  }

  /// Get the previous Saturday for a given date
  static DateTime getPreviousSaturday(DateTime fromDate) {
    int daysSinceSaturday = (fromDate.weekday - examDay + 7) % 7;
    if (daysSinceSaturday == 0) daysSinceSaturday = 7;
    return DateTime(
      fromDate.year,
      fromDate.month,
      fromDate.day - daysSinceSaturday,
      examStartHour,
      examStartMinute,
    );
  }

  /// Calculate exam time slots for multiple subjects on Saturday
  ///
  /// Returns a list of exam sessions with start and end times
  /// Example for 3 subjects:
  /// - Subject A: 10:30 - 12:00
  /// - Subject B: 12:00 - 13:30
  /// - Subject C: 13:30 - 15:00
  static List<ExamTimeSlot> calculateExamTimeSlots({
    required DateTime saturdayDate,
    required List<String> subjects,
    List<double>? coveragePercentages, // Optional: prioritize by coverage
  }) {
    if (subjects.isEmpty) return [];

    // Ensure we're on a Saturday
    DateTime examDate = saturdayDate;
    if (saturdayDate.weekday != examDay) {
      examDate = getNextSaturday(saturdayDate);
    }

    // Start at 10:30 AM
    DateTime currentStartTime = DateTime(
      examDate.year,
      examDate.month,
      examDate.day,
      examStartHour,
      examStartMinute,
    );

    final slots = <ExamTimeSlot>[];

    // Sort subjects by coverage if percentages provided (highest coverage first)
    List<String> orderedSubjects;
    if (coveragePercentages != null &&
        coveragePercentages.length == subjects.length) {
      final indexed = List.generate(
        subjects.length,
        (i) => MapEntry(subjects[i], coveragePercentages[i]),
      );
      indexed.sort((a, b) => b.value.compareTo(a.value));
      orderedSubjects = indexed.map((e) => e.key).toList();
    } else {
      orderedSubjects = subjects;
    }

    // Limit to max exams per Saturday
    final subjectsToSchedule =
        orderedSubjects.take(maxExamsPerSaturday).toList();

    for (int i = 0; i < subjectsToSchedule.length; i++) {
      final subject = subjectsToSchedule[i];

      final endTime = currentStartTime.add(
        Duration(minutes: examDurationMinutes),
      );

      slots.add(ExamTimeSlot(
        subject: subject,
        sessionNumber: i + 1,
        startTime: currentStartTime,
        endTime: endTime,
        durationMinutes: examDurationMinutes,
      ));

      // Move to next slot (add break if configured)
      currentStartTime = endTime.add(
        Duration(minutes: breakBetweenExamsMinutes),
      );
    }

    return slots;
  }

  /// Get study days in a date range (excludes weekends)
  static List<DateTime> getStudyDaysInRange(DateTime start, DateTime end) {
    final days = <DateTime>[];
    DateTime current = start;

    while (!current.isAfter(end)) {
      if (isStudyDay(current)) {
        days.add(DateTime(current.year, current.month, current.day));
      }
      current = current.add(const Duration(days: 1));
    }

    return days;
  }

  /// Get all Saturdays (exam days) in a date range
  static List<DateTime> getExamDaysInRange(DateTime start, DateTime end) {
    final days = <DateTime>[];
    DateTime current = start;

    while (!current.isAfter(end)) {
      if (isExamDay(current)) {
        days.add(DateTime(
          current.year,
          current.month,
          current.day,
          examStartHour,
          examStartMinute,
        ));
      }
      current = current.add(const Duration(days: 1));
    }

    return days;
  }

  /// Get human-readable day type description
  static String getDayTypeDescription(StudyDayType type) {
    switch (type) {
      case StudyDayType.study:
        return 'Study Day';
      case StudyDayType.exam:
        return 'Exam Day';
      case StudyDayType.free:
        return 'Rest Day';
    }
  }

  /// Get weekday name from DateTime
  static String getWeekdayName(DateTime date) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[date.weekday - 1];
  }

  /// Format time slot for display (e.g., "10:30 - 12:00")
  static String formatTimeSlot(DateTime start, DateTime end) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(start.hour)}:${twoDigits(start.minute)} - '
        '${twoDigits(end.hour)}:${twoDigits(end.minute)}';
  }

  /// Debug: Print schedule summary
  static void debugPrintSchedule(DateTime weekStart) {
    debugPrint('📅 Weekly Schedule Summary:');
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final type = getDayType(day);
      final typeName = getDayTypeDescription(type);
      final dayName = getWeekdayName(day);
      debugPrint('   $dayName: $typeName');
    }
  }
}

/// Represents a single exam time slot on Saturday
class ExamTimeSlot {
  final String subject;
  final int sessionNumber;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;

  const ExamTimeSlot({
    required this.subject,
    required this.sessionNumber,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
  });

  /// Format as human-readable string
  String get formattedTimeRange =>
      WeeklyScheduleConfig.formatTimeSlot(startTime, endTime);

  /// Get display string (e.g., "Session 1: Mathematics (10:30 - 12:00)")
  String get displayString =>
      'Session $sessionNumber: $subject ($formattedTimeRange)';

  /// Convert to map for Firestore
  Map<String, dynamic> toMap() => {
        'subject': subject,
        'sessionNumber': sessionNumber,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'durationMinutes': durationMinutes,
      };

  /// Create from Firestore map
  factory ExamTimeSlot.fromMap(Map<String, dynamic> map) {
    return ExamTimeSlot(
      subject: map['subject'] ?? '',
      sessionNumber: map['sessionNumber'] ?? 0,
      startTime: DateTime.parse(map['startTime']),
      endTime: DateTime.parse(map['endTime']),
      durationMinutes: map['durationMinutes'] ?? 90,
    );
  }

  @override
  String toString() => displayString;
}

/// Weekly coverage tracking per subject
class SubjectWeeklyCoverage {
  final String subject;
  final String courseId;
  final List<String> topicsCovered;
  final int lessonsCompleted;
  final int totalLessonsPlanned;
  final double coveragePercentage;
  final int studyMinutes;
  final DateTime weekStart;
  final DateTime weekEnd;

  const SubjectWeeklyCoverage({
    required this.subject,
    required this.courseId,
    required this.topicsCovered,
    required this.lessonsCompleted,
    required this.totalLessonsPlanned,
    required this.coveragePercentage,
    required this.studyMinutes,
    required this.weekStart,
    required this.weekEnd,
  });

  /// Calculate exam question count based on coverage
  /// More coverage = more questions (10-30 questions range)
  int get recommendedQuestionCount {
    if (coveragePercentage < 0.3) return 10;
    if (coveragePercentage < 0.6) return 15;
    if (coveragePercentage < 0.8) return 20;
    return 25;
  }

  Map<String, dynamic> toMap() => {
        'subject': subject,
        'courseId': courseId,
        'topicsCovered': topicsCovered,
        'lessonsCompleted': lessonsCompleted,
        'totalLessonsPlanned': totalLessonsPlanned,
        'coveragePercentage': coveragePercentage,
        'studyMinutes': studyMinutes,
        'weekStart': weekStart.toIso8601String(),
        'weekEnd': weekEnd.toIso8601String(),
      };

  factory SubjectWeeklyCoverage.fromMap(Map<String, dynamic> map) {
    return SubjectWeeklyCoverage(
      subject: map['subject'] ?? '',
      courseId: map['courseId'] ?? '',
      topicsCovered: List<String>.from(map['topicsCovered'] ?? []),
      lessonsCompleted: map['lessonsCompleted'] ?? 0,
      totalLessonsPlanned: map['totalLessonsPlanned'] ?? 0,
      coveragePercentage: (map['coveragePercentage'] ?? 0).toDouble(),
      studyMinutes: map['studyMinutes'] ?? 0,
      weekStart: DateTime.parse(map['weekStart']),
      weekEnd: DateTime.parse(map['weekEnd']),
    );
  }
}
