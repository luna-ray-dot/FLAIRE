import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================================================
// REVOLUTIONARY COURSE SCHEDULING SYSTEM
// "Like Real School - Each Course Has Its Own Days & Times"
// ============================================================================

/// Course complexity determines scheduling strategy
enum CourseComplexity {
  technical, // Math, Physics, Chemistry - needs frequent short sessions
  conceptual, // Philosophy, Theory - needs deeper reflection time
  memorization, // Languages, History dates - benefits from spaced repetition
  skillBased, // Programming, Lab work - hands-on practice sessions
  reading, // Literature, Essays - longer, less frequent sessions
}

/// How often course should meet per week
enum StudyFrequency {
  daily, // 5x week (Mon-Fri) - intensive courses near exam
  frequent, // 3x week (Mon/Wed/Fri) - regular courses
  moderate, // 2x week (Tue/Thu) - lighter courses
  weekly, // 1x week - review-only or long-term prep
}

/// Optimal time-of-day for different content types
enum OptimalTimeOfDay {
  earlyMorning, // 6am-9am - Peak cognitive performance
  morning, // 9am-12pm - High focus, good for complex tasks
  afternoon, // 12pm-3pm - Post-lunch dip, lighter content
  lateAfternoon, // 3pm-6pm - Second wind, good for practice
  evening, // 6pm-9pm - Consolidation, review, reading
}

/// Different types of study sessions
enum SessionType {
  introduction, // First lesson: Big picture overview
  foundation, // Core concept building (30% of course)
  deepDive, // Complex topic exploration (40% of course)
  practice, // Problem-solving, exercises (20% of course)
  review, // Spaced repetition review (5% of course)
  synthesis, // Connect concepts, projects (3% of course)
  examPrep, // Mock tests, strategy (2% of course)
}

/// Day and time slot for scheduling
class DayTimeSlot {
  final int dayOfWeek; // 1=Mon, 2=Tue, ..., 5=Fri
  final OptimalTimeOfDay timeOfDay;

  DayTimeSlot({
    required this.dayOfWeek,
    required this.timeOfDay,
  });

  DateTime getScheduledTime(DateTime weekStart) {
    final dayOffset = dayOfWeek - 1;
    final date = weekStart.add(Duration(days: dayOffset));

    final baseHour = switch (timeOfDay) {
      OptimalTimeOfDay.earlyMorning => 7,
      OptimalTimeOfDay.morning => 10,
      OptimalTimeOfDay.afternoon => 1,
      OptimalTimeOfDay.lateAfternoon => 4,
      OptimalTimeOfDay.evening => 7,
    };

    return DateTime(date.year, date.month, date.day, baseHour, 0);
  }

  @override
  String toString() {
    final dayName =
        ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'][dayOfWeek - 1];
    final timeStr = timeOfDay.toString().split('.').last;
    return '$dayName $timeStr';
  }
}

/// Result of content analysis
class ContentAnalysisResult {
  final CourseComplexity complexity;
  final int estimatedHoursNeeded;
  final List<String> prerequisiteChain; // Topics in dependency order
  final double visualContentRatio; // 0.0-1.0
  final List<String> practiceOpportunities;

  // Cognitive metrics
  final double abstractionLevel; // 0.0 (concrete) to 1.0 (abstract)
  final double formulaDensity; // % of content with equations
  final int vocabularyComplexity; // Number of new terms

  ContentAnalysisResult({
    required this.complexity,
    required this.estimatedHoursNeeded,
    required this.prerequisiteChain,
    required this.visualContentRatio,
    required this.practiceOpportunities,
    required this.abstractionLevel,
    required this.formulaDensity,
    required this.vocabularyComplexity,
  });
}

/// Recommended meeting frequency for course
class FrequencyRecommendation {
  final StudyFrequency frequency;
  final int sessionsPerWeek;
  final int minutesPerSession;
  final String rationale;

  FrequencyRecommendation({
    required this.frequency,
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.rationale,
  });

  List<int> getOptimalDayIndices() {
    return switch (frequency) {
      StudyFrequency.frequent => [1, 3, 5], // Mon, Wed, Fri
      StudyFrequency.moderate => [2, 4], // Tue, Thu
      StudyFrequency.daily => [1, 2, 3, 4, 5], // Mon-Fri
      StudyFrequency.weekly => [3], // Wed (midweek)
    };
  }
}

/// Time preference based on course type
class TimePreference {
  final OptimalTimeOfDay optimal;
  final String reason;
  final double energyLevel; // 0.0-1.0

  TimePreference({
    required this.optimal,
    required this.reason,
    required this.energyLevel,
  });
}

/// Individual session plan
class SessionPlan {
  final String id;
  final SessionType type;
  final String topic;
  final int durationMinutes;
  final List<String> learningObjectives;
  final List<String> activities;
  final int flashcardsToGenerate;
  final bool includeQuiz;
  final List<String> prerequisiteTopics;
  final DateTime scheduledDate;
  final OptimalTimeOfDay scheduledTime;

  // Spaced repetition metadata
  final DateTime? nextReviewDate;
  final List<String>? reviewsOfPreviousLessons;

  SessionPlan({
    required this.id,
    required this.type,
    required this.topic,
    required this.durationMinutes,
    required this.learningObjectives,
    required this.activities,
    required this.flashcardsToGenerate,
    required this.includeQuiz,
    required this.prerequisiteTopics,
    required this.scheduledDate,
    required this.scheduledTime,
    this.nextReviewDate,
    this.reviewsOfPreviousLessons,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'topic': topic,
      'durationMinutes': durationMinutes,
      'learningObjectives': learningObjectives,
      'activities': activities,
      'flashcardsToGenerate': flashcardsToGenerate,
      'includeQuiz': includeQuiz,
      'prerequisiteTopics': prerequisiteTopics,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'scheduledTime': scheduledTime.toString().split('.').last,
      'nextReviewDate':
          nextReviewDate != null ? Timestamp.fromDate(nextReviewDate!) : null,
      'reviewsOfPreviousLessons': reviewsOfPreviousLessons,
    };
  }
}

/// Complete course schedule
class CourseSchedule {
  final String courseId;
  final String courseName;
  final CourseComplexity complexity;
  final StudyFrequency frequency;
  final List<DayTimeSlot> meetingSlots;
  final List<SessionPlan> sessions;
  final DateTime startDate;
  final DateTime examDate;

  CourseSchedule({
    required this.courseId,
    required this.courseName,
    required this.complexity,
    required this.frequency,
    required this.meetingSlots,
    required this.sessions,
    required this.startDate,
    required this.examDate,
  });

  int get totalSessions => sessions.length;
  int get totalStudyHours =>
      sessions.fold(0, (acc, s) => acc + s.durationMinutes) ~/ 60;
}

// ============================================================================
// INTELLIGENT CONTENT ANALYZER
// ============================================================================

class ContentAnalyzerService {
  /// Analyze document to determine optimal scheduling strategy
  ContentAnalysisResult analyzeDocument(String content, String subject) {
    final wordCount = content.split(RegExp(r'\s+')).length;

    // Detect subject type
    final complexity = _detectComplexity(subject, content);

    // Count formulas, definitions, examples
    final formulaCount = _countFormulas(content);
    final exampleCount = _countExamples(content);

    // Calculate metrics
    final abstractionLevel = _measureAbstraction(content);
    final formulaDensity = wordCount > 0 ? formulaCount / wordCount : 0.0;
    final vocabularyComplexity = _countNewTerms(content);

    // Extract prerequisite chain
    final prerequisites = _extractPrerequisites(content);

    return ContentAnalysisResult(
      complexity: complexity,
      estimatedHoursNeeded: _calculateHoursFromWordCount(wordCount),
      prerequisiteChain: prerequisites,
      visualContentRatio: _calculateVisualNeed(formulaCount, exampleCount),
      practiceOpportunities: _identifyPracticeTopics(content),
      abstractionLevel: abstractionLevel,
      formulaDensity: formulaDensity,
      vocabularyComplexity: vocabularyComplexity,
    );
  }

  CourseComplexity _detectComplexity(String subject, String content) {
    final subjectLower = subject.toLowerCase();
    final contentLower = content.toLowerCase();

    // Technical subjects
    if (subjectLower.contains('math') ||
        subjectLower.contains('physics') ||
        subjectLower.contains('chemistry') ||
        subjectLower.contains('calculus') ||
        contentLower.contains('theorem') ||
        contentLower.contains('equation') ||
        _countFormulas(content) > content.length * 0.05) {
      return CourseComplexity.technical;
    }

    // Skill-based subjects
    if (subjectLower.contains('programming') ||
        subjectLower.contains('coding') ||
        subjectLower.contains('lab') ||
        contentLower.contains('function') ||
        contentLower.contains('algorithm')) {
      return CourseComplexity.skillBased;
    }

    // Memorization subjects
    if (subjectLower.contains('history') ||
        subjectLower.contains('language') ||
        subjectLower.contains('vocabulary') ||
        _countDefinitions(content) > 20) {
      return CourseComplexity.memorization;
    }

    // Reading-heavy subjects
    if (subjectLower.contains('literature') ||
        subjectLower.contains('essay') ||
        subjectLower.contains('novel') ||
        content.split('\n').length > 100) {
      return CourseComplexity.reading;
    }

    // Default: conceptual
    return CourseComplexity.conceptual;
  }

  int _countFormulas(String content) {
    // Count mathematical expressions: x^2, f(x), ∫, Σ, etc.
    final formulaPatterns = [
      RegExp(r'\^[0-9]'), // Powers
      RegExp(r'[∫∑∏√π∞]'), // Math symbols
      RegExp(r'[a-z]\([a-z]\)'), // Functions like f(x)
      RegExp(r'=\s*[0-9]+'), // Equations
    ];

    return formulaPatterns.fold(
        0, (acc, pattern) => acc + pattern.allMatches(content).length);
  }

  int _countDefinitions(String content) {
    // Count definition patterns: "X is defined as", "X means", "X refers to"
    final defPatterns = [
      RegExp(r'is defined as', caseSensitive: false),
      RegExp(r'refers to', caseSensitive: false),
      RegExp(r'means that', caseSensitive: false),
      RegExp(r':\s*[A-Z]'), // Colon followed by definition
    ];

    return defPatterns.fold(
        0, (acc, pattern) => acc + pattern.allMatches(content).length);
  }

  int _countExamples(String content) {
    final examplePatterns = [
      RegExp(r'for example', caseSensitive: false),
      RegExp(r'such as', caseSensitive: false),
      RegExp(r'e\.g\.', caseSensitive: false),
    ];

    return examplePatterns.fold(
        0, (acc, pattern) => acc + pattern.allMatches(content).length);
  }

  double _measureAbstraction(String content) {
    // Abstract words indicate higher complexity
    final abstractTerms = [
      'concept',
      'theory',
      'principle',
      'abstract',
      'philosophical',
      'metaphor'
    ];
    final concreteTerms = [
      'example',
      'diagram',
      'step',
      'procedure',
      'list',
      'formula'
    ];

    final abstractCount = abstractTerms.fold(
        0,
        (acc, term) =>
            acc +
            RegExp(term, caseSensitive: false).allMatches(content).length);
    final concreteCount = concreteTerms.fold(
        0,
        (acc, term) =>
            acc +
            RegExp(term, caseSensitive: false).allMatches(content).length);

    final total = abstractCount + concreteCount;
    return total > 0 ? abstractCount / total : 0.5;
  }

  int _countNewTerms(String content) {
    // Count capitalized technical terms
    final technicalTerms =
        RegExp(r'\b[A-Z][a-z]+(?:\s+[A-Z][a-z]+)*\b').allMatches(content);
    return technicalTerms.length;
  }

  int _calculateHoursFromWordCount(int wordCount) {
    // Reading speed: ~200 words/minute
    // Add time for practice, note-taking, review
    final readingMinutes = wordCount / 200;
    final totalMinutes = readingMinutes * 3; // 3x for study vs. just reading
    return (totalMinutes / 60).ceil();
  }

  double _calculateVisualNeed(int formulaCount, int exampleCount) {
    // More formulas/examples = higher visual need
    final total = formulaCount + exampleCount;
    if (total < 5) return 0.1;
    if (total < 20) return 0.3;
    if (total < 50) return 0.5;
    return 0.7;
  }

  List<String> _extractPrerequisites(String content) {
    // Extract chapter/section titles as prerequisite chain
    final chapters = <String>[];

    // Match patterns like "Chapter 1:", "Section 2.3:", "Part A:"
    final patterns = [
      RegExp(r'Chapter\s+\d+[:.]\s*([^\n]+)', caseSensitive: false),
      RegExp(r'Section\s+[\d.]+[:.]\s*([^\n]+)', caseSensitive: false),
      RegExp(r'Part\s+[A-Z][:.]\s*([^\n]+)', caseSensitive: false),
      RegExp(r'^#{1,3}\s+([^\n]+)', multiLine: true), // Markdown headers
    ];

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(content)) {
        if (match.groupCount > 0) {
          final title = match.group(1)?.trim();
          if (title != null && title.isNotEmpty && title.length < 100) {
            chapters.add(title);
          }
        }
      }
    }

    // If no chapters found, create generic ones based on content length
    if (chapters.isEmpty) {
      final wordCount = content.split(RegExp(r'\s+')).length;
      final estimatedChapters = (wordCount / 1000).ceil();
      for (int i = 1; i <= estimatedChapters; i++) {
        chapters.add('Topic $i');
      }
    }

    return chapters.take(20).toList(); // Max 20 topics
  }

  List<String> _identifyPracticeTopics(String content) {
    // Find topics that need hands-on practice
    final practiceKeywords = [
      'exercise',
      'problem',
      'practice',
      'lab',
      'experiment',
      'quiz',
      'homework'
    ];

    final practiceTopics = <String>[];
    for (final keyword in practiceKeywords) {
      final matches = RegExp('$keyword[s]?:\\s*([^\n]+)', caseSensitive: false)
          .allMatches(content);
      for (final match in matches) {
        if (match.groupCount > 0) {
          final topic = match.group(1)?.trim();
          if (topic != null && topic.length < 100) {
            practiceTopics.add(topic);
          }
        }
      }
    }

    return practiceTopics.take(10).toList();
  }
}

// ============================================================================
// FREQUENCY CALCULATOR
// ============================================================================

class FrequencyCalculatorService {
  FrequencyRecommendation calculate({
    required ContentAnalysisResult analysis,
    required int daysUntilExam,
    required int totalContentHours,
  }) {
    // Technical courses need frequency
    if (analysis.complexity == CourseComplexity.technical) {
      if (daysUntilExam < 14) {
        return FrequencyRecommendation(
          frequency: StudyFrequency.daily,
          sessionsPerWeek: 5,
          minutesPerSession: 60,
          rationale:
              'Technical content + urgent deadline requires daily practice',
        );
      } else {
        return FrequencyRecommendation(
          frequency: StudyFrequency.frequent,
          sessionsPerWeek: 3,
          minutesPerSession: 90,
          rationale: 'Technical mastery benefits from frequent short sessions',
        );
      }
    }

    // Reading-heavy courses need longer, less frequent sessions
    if (analysis.complexity == CourseComplexity.reading) {
      return FrequencyRecommendation(
        frequency: StudyFrequency.moderate,
        sessionsPerWeek: 2,
        minutesPerSession: 120,
        rationale: 'Deep reading requires focused, uninterrupted time blocks',
      );
    }

    // Memorization courses benefit from spaced repetition
    if (analysis.complexity == CourseComplexity.memorization) {
      return FrequencyRecommendation(
        frequency: StudyFrequency.frequent,
        sessionsPerWeek: 3,
        minutesPerSession: 45,
        rationale:
            'Spaced repetition: frequent short sessions optimize retention',
      );
    }

    // Skill-based needs practice time
    if (analysis.complexity == CourseComplexity.skillBased) {
      return FrequencyRecommendation(
        frequency: StudyFrequency.moderate,
        sessionsPerWeek: 2,
        minutesPerSession: 90,
        rationale: 'Hands-on skills development requires extended practice',
      );
    }

    // Default: balanced approach
    return FrequencyRecommendation(
      frequency: StudyFrequency.frequent,
      sessionsPerWeek: 3,
      minutesPerSession: 75,
      rationale: 'Balanced schedule for mixed content types',
    );
  }

  TimePreference selectOptimalTime(CourseComplexity complexity) {
    return switch (complexity) {
      CourseComplexity.technical => TimePreference(
          optimal: OptimalTimeOfDay.morning,
          reason: 'Technical problem-solving requires peak cognitive function',
          energyLevel: 0.95,
        ),
      CourseComplexity.conceptual => TimePreference(
          optimal: OptimalTimeOfDay.lateAfternoon,
          reason: 'Conceptual thinking benefits from relaxed, creative mindset',
          energyLevel: 0.75,
        ),
      CourseComplexity.memorization => TimePreference(
          optimal: OptimalTimeOfDay.evening,
          reason: 'Memory consolidation is enhanced by studying before sleep',
          energyLevel: 0.65,
        ),
      CourseComplexity.skillBased => TimePreference(
          optimal: OptimalTimeOfDay.afternoon,
          reason: 'Hands-on practice works well in moderate-energy periods',
          energyLevel: 0.70,
        ),
      CourseComplexity.reading => TimePreference(
          optimal: OptimalTimeOfDay.evening,
          reason: 'Reading comprehension is relaxed evening activity',
          energyLevel: 0.60,
        ),
    };
  }
}

// ============================================================================
// TO BE CONTINUED: Multi-Course Scheduler, Spaced Repetition Engine, etc.
// ============================================================================
