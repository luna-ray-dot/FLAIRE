import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/study_session.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';
import 'study_plan_service.dart';
import 'predictive_intervention_service.dart';

/// AI-powered study scheduler that automatically generates and adapts study plans
/// based on user performance, behavior patterns, and predictive analytics
class AISchedulerIntegrationService {
  factory AISchedulerIntegrationService() => _instance;
  AISchedulerIntegrationService._internal();
  static final AISchedulerIntegrationService _instance =
      AISchedulerIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StudyPlanService _studyPlanService = StudyPlanService();
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final PredictiveInterventionService _interventionService =
      PredictiveInterventionService();

  /// Auto-generate study plan when user completes first study session
  Future<void> onFirstStudySession({
    required String userId,
    required String subject,
  }) async {
    try {
      Logger.info('Triggering auto study plan generation for user: $userId');

      // Check if user already has active plans
      final existingPlans = await _studyPlanService.getActiveStudyPlans(userId);
      if (existingPlans.isNotEmpty) {
        Logger.info(
            'User already has active study plans, skipping auto-generation');
        return;
      }

      // Get user preferences and performance data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      final dailyHours = userData['studyHoursPerDay'] ?? 2;
      final subjects = List<String>.from(userData['subjects'] ?? [subject]);
      final goals = List<String>.from(userData['learningGoals'] ??
          ['Improve understanding', 'Prepare for exams']);

      // Generate initial study plan
      final plan = await _studyPlanService.generatePersonalizedStudyPlan(
        userId: userId,
        goals: goals,
        dailyHoursAvailable: dailyHours,
        subjects: subjects.isEmpty ? [subject] : subjects,
      );

      // Save plan
      await _studyPlanService.saveStudyPlan(plan);

      Logger.info('Auto-generated study plan for user: $userId');
    } catch (e) {
      Logger.error('Error auto-generating study plan: $e');
    }
  }

  /// Adapt study plan based on completed session performance
  Future<void> onStudySessionCompleted({
    required String userId,
    required StudySession session,
    required double performanceScore,
    required String subject,
  }) async {
    try {
      Logger.info('Adapting study plan based on session: ${session.id}');

      // Get active plans
      final plans = await _studyPlanService.getActiveStudyPlans(userId);
      if (plans.isEmpty) {
        Logger.info('No active plans to adapt');
        return;
      }

      // Get performance metrics
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      final weakAreas = List<String>.from(metrics['weakAreas'] ?? []);
      final topicMetrics =
          Map<String, dynamic>.from(metrics['topicMetrics'] ?? {});

      // Check if plan needs adaptation
      final shouldAdapt = _shouldAdaptPlan(
        performanceScore: performanceScore,
        weakAreas: weakAreas,
        topicMetrics: topicMetrics,
        subject: subject,
      );

      if (shouldAdapt) {
        await _adaptExistingPlan(
          userId: userId,
          plan: plans.first,
          weakAreas: weakAreas,
          performanceScore: performanceScore,
        );
      }

      // Check for interventions
      await _interventionService.checkAndCreateInterventions(userId: userId);
    } catch (e) {
      Logger.error('Error adapting study plan: $e');
    }
  }

  /// Auto-schedule next study session based on spaced repetition and availability
  Future<DateTime?> suggestNextSessionTime({
    required String userId,
    required String subject,
  }) async {
    try {
      Logger.info('Suggesting next session time for subject: $subject');

      // Get user's typical study patterns
      final patterns = await _analyzeStudyPatterns(userId);

      // Get active study plan
      final plans = await _studyPlanService.getActiveStudyPlans(userId);
      if (plans.isEmpty) {
        return _suggestBasedOnPatterns(patterns);
      }

      // Get today's tasks from plan
      final now = DateTime.now();
      final dayOfWeek = _getDayOfWeek(now);
      final todayTasks = plans.first.dailyTasks[dayOfWeek] ?? [];

      // Find relevant task for subject
      final relevantTask = todayTasks
          .where((task) =>
              task.topic?.toLowerCase().contains(subject.toLowerCase()) ??
              false)
          .firstOrNull;

      if (relevantTask != null && !relevantTask.isCompleted) {
        // Suggest based on user's peak productivity hours
        return _suggestFromPeakHours(patterns);
      }

      // Fall back to spaced repetition
      return _suggestBasedOnSpacedRepetition(userId, subject);
    } catch (e) {
      Logger.error('Error suggesting next session time: $e');
      return null;
    }
  }

  /// Generate weekly schedule recommendations
  Future<Map<String, dynamic>> generateWeeklySchedule({
    required String userId,
  }) async {
    try {
      Logger.info('Generating weekly schedule for user: $userId');

      // Get active plans
      final plans = await _studyPlanService.getActiveStudyPlans(userId);
      if (plans.isEmpty) {
        return {
          'hasSchedule': false,
          'message':
              'No active study plan. Create one to get personalized schedule.',
        };
      }

      final plan = plans.first;

      // Get user's study patterns
      final patterns = await _analyzeStudyPatterns(userId);

      // Build weekly schedule
      final schedule = <String, List<Map<String, dynamic>>>{};
      final daysOfWeek = [
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'friday',
        'saturday',
        'sunday'
      ];

      for (final day in daysOfWeek) {
        final tasks = plan.dailyTasks[day] ?? [];
        final scheduledTasks = <Map<String, dynamic>>[];

        for (final task in tasks) {
          final suggestedTime = _suggestTaskTime(
            task: task,
            patterns: patterns,
            dayOfWeek: day,
          );

          scheduledTasks.add({
            'task': task,
            'suggestedTime': suggestedTime,
            'duration': task.estimatedMinutes,
            'priority': task.priority,
          });
        }

        schedule[day] = scheduledTasks;
      }

      return {
        'hasSchedule': true,
        'plan': plan,
        'schedule': schedule,
        'patterns': patterns,
      };
    } catch (e) {
      Logger.error('Error generating weekly schedule: $e');
      return {'hasSchedule': false, 'error': e.toString()};
    }
  }

  /// Check if study plan should be adapted
  bool _shouldAdaptPlan({
    required double performanceScore,
    required List<String> weakAreas,
    required Map<String, dynamic> topicMetrics,
    required String subject,
  }) {
    // Adapt if performance is consistently low
    if (performanceScore < 0.6) {
      return true;
    }

    // Adapt if new weak areas emerge
    if (weakAreas.contains(subject)) {
      return true;
    }

    // Adapt if topic metrics show declining trend
    final metrics = topicMetrics[subject];
    if (metrics != null && metrics is Map) {
      final trend = metrics['trend'] ?? 'stable';
      if (trend == 'declining') {
        return true;
      }
    }

    return false;
  }

  /// Adapt existing study plan based on performance
  Future<void> _adaptExistingPlan({
    required String userId,
    required StudyPlan plan,
    required List<String> weakAreas,
    required double performanceScore,
  }) async {
    try {
      Logger.info('Adapting plan ${plan.id} for user: $userId');

      // Get current day
      final now = DateTime.now();
      final dayOfWeek = _getDayOfWeek(now);
      final todayTasks = plan.dailyTasks[dayOfWeek] ?? [];

      // Add more review tasks for weak areas
      final newTasks = <StudyTask>[];
      for (final weakArea in weakAreas) {
        // Check if already has task for this weak area
        final hasTask = todayTasks.any((task) =>
            task.topic?.toLowerCase().contains(weakArea.toLowerCase()) ??
            false);

        if (!hasTask && newTasks.length < 2) {
          newTasks.add(StudyTask(
            id: 'adaptive_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Review $weakArea',
            description: 'Additional review session for weak area: $weakArea',
            estimatedMinutes: 30,
            priority: 'high',
            taskType: 'review',
            topic: weakArea,
            resources: ['Study materials', 'Practice questions'],
          ));
        }
      }

      if (newTasks.isNotEmpty) {
        // Update plan in Firestore
        final updatedTasks = [...todayTasks, ...newTasks];
        final updatedDailyTasks =
            Map<String, List<StudyTask>>.from(plan.dailyTasks);
        updatedDailyTasks[dayOfWeek] = updatedTasks;

        await _firestore.collection('study_plans').doc(plan.id).update({
          'dailyTasks': updatedDailyTasks.map((day, tasks) => MapEntry(
                day,
                tasks.map((t) => t.toMap()).toList(),
              )),
          'lastAdaptedAt': FieldValue.serverTimestamp(),
          'adaptationReason': 'Performance-based: weak areas detected',
        });

        Logger.info('Added ${newTasks.length} adaptive tasks to plan');
      }
    } catch (e) {
      Logger.error('Error adapting plan: $e');
    }
  }

  /// Analyze user's study patterns
  Future<Map<String, dynamic>> _analyzeStudyPatterns(String userId) async {
    try {
      // Get last 30 days of study sessions
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('createdAt', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'peakHours': [14, 15, 16], // Default afternoon
          'preferredDays': ['monday', 'wednesday', 'friday'],
          'averageDuration': 45,
          'consistencyScore': 0.0,
        };
      }

      // Analyze time of day preferences
      final hourCounts = <int, int>{};
      final dayCounts = <String, int>{};
      final durations = <int>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        final duration = data['duration'] ?? 0;

        if (createdAt != null) {
          // Track hour
          final hour = createdAt.hour;
          hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;

          // Track day
          final day = _getDayOfWeek(createdAt);
          dayCounts[day] = (dayCounts[day] ?? 0) + 1;

          // Track duration
          if (duration > 0) {
            durations.add(duration);
          }
        }
      }

      // Find peak hours (top 3)
      final peakHours = hourCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topHours = peakHours.take(3).map((e) => e.key).toList();

      // Find preferred days (top 3)
      final preferredDays = dayCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topDays = preferredDays.take(3).map((e) => e.key).toList();

      // Calculate average duration
      final avgDuration = durations.isEmpty
          ? 45
          : durations.reduce((a, b) => a + b) ~/ durations.length;

      // Calculate consistency score (0-1)
      final sessionCount = snapshot.docs.length;
      final expectedSessions = 30; // Ideally 1 per day
      final consistencyScore =
          (sessionCount / expectedSessions).clamp(0.0, 1.0);

      return {
        'peakHours': topHours.isEmpty ? [14, 15, 16] : topHours,
        'preferredDays':
            topDays.isEmpty ? ['monday', 'wednesday', 'friday'] : topDays,
        'averageDuration': avgDuration,
        'consistencyScore': consistencyScore,
        'totalSessions': sessionCount,
      };
    } catch (e) {
      Logger.error('Error analyzing study patterns: $e');
      return {
        'peakHours': [14, 15, 16],
        'preferredDays': ['monday', 'wednesday', 'friday'],
        'averageDuration': 45,
        'consistencyScore': 0.0,
      };
    }
  }

  /// Suggest next session time based on patterns
  DateTime _suggestBasedOnPatterns(Map<String, dynamic> patterns) {
    final peakHours = List<int>.from(patterns['peakHours'] ?? [14, 15, 16]);
    final preferredDays = List<String>.from(
        patterns['preferredDays'] ?? ['monday', 'wednesday', 'friday']);

    final now = DateTime.now();
    final currentDay = _getDayOfWeek(now);

    // If today is a preferred day and within peak hours
    if (preferredDays.contains(currentDay)) {
      for (final hour in peakHours) {
        final suggestedTime = DateTime(now.year, now.month, now.day, hour);
        if (suggestedTime.isAfter(now)) {
          return suggestedTime;
        }
      }
    }

    // Otherwise, suggest next preferred day at first peak hour
    final daysOfWeek = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    final currentDayIndex = daysOfWeek.indexOf(currentDay);

    for (int i = 1; i <= 7; i++) {
      final nextDayIndex = (currentDayIndex + i) % 7;
      final nextDay = daysOfWeek[nextDayIndex];

      if (preferredDays.contains(nextDay)) {
        final suggestedDate = now.add(Duration(days: i));
        final hour = peakHours.first;
        return DateTime(
            suggestedDate.year, suggestedDate.month, suggestedDate.day, hour);
      }
    }

    // Fallback: tomorrow at 2 PM
    final tomorrow = now.add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14);
  }

  /// Suggest session time from peak hours
  DateTime _suggestFromPeakHours(Map<String, dynamic> patterns) {
    final peakHours = List<int>.from(patterns['peakHours'] ?? [14, 15, 16]);
    final now = DateTime.now();

    // Find next available peak hour today
    for (final hour in peakHours) {
      final suggestedTime = DateTime(now.year, now.month, now.day, hour);
      if (suggestedTime.isAfter(now.add(const Duration(hours: 1)))) {
        return suggestedTime;
      }
    }

    // Otherwise, suggest first peak hour tomorrow
    final tomorrow = now.add(const Duration(days: 1));
    final hour = peakHours.first;
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, hour);
  }

  /// Suggest based on spaced repetition algorithm
  Future<DateTime> _suggestBasedOnSpacedRepetition(
      String userId, String subject) async {
    try {
      // Get last session for this subject
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('subject', isEqualTo: subject)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        // No previous session, suggest today
        return DateTime.now().add(const Duration(hours: 2));
      }

      final lastSession = snapshot.docs.first.data();
      final lastSessionTime = (lastSession['createdAt'] as Timestamp).toDate();
      final performance = lastSession['performanceScore'] ?? 0.7;

      // Calculate interval based on performance
      int intervalDays;
      if (performance >= 0.9) {
        intervalDays = 7; // Weekly review for mastered content
      } else if (performance >= 0.7) {
        intervalDays = 3; // Every 3 days for good performance
      } else {
        intervalDays = 1; // Daily review for weak areas
      }

      final suggestedDate = lastSessionTime.add(Duration(days: intervalDays));

      // If suggested date is in the past, suggest tomorrow
      if (suggestedDate.isBefore(DateTime.now())) {
        final tomorrow = DateTime.now().add(const Duration(days: 1));
        return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14);
      }

      return DateTime(
          suggestedDate.year, suggestedDate.month, suggestedDate.day, 14);
    } catch (e) {
      Logger.error('Error calculating spaced repetition: $e');
      return DateTime.now().add(const Duration(days: 1, hours: 14));
    }
  }

  /// Suggest specific time for a task
  DateTime _suggestTaskTime({
    required StudyTask task,
    required Map<String, dynamic> patterns,
    required String dayOfWeek,
  }) {
    final peakHours = List<int>.from(patterns['peakHours'] ?? [14, 15, 16]);

    // High priority tasks get first peak hour
    // Medium priority tasks get second peak hour
    // Low priority tasks get third peak hour
    int hourIndex = 0;
    if (task.priority == 'medium' && peakHours.length > 1) {
      hourIndex = 1;
    } else if (task.priority == 'low' && peakHours.length > 2) {
      hourIndex = 2;
    }

    final hour = peakHours[hourIndex];

    // Calculate date for the day of week
    final now = DateTime.now();
    final daysOfWeek = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    final targetDayIndex = daysOfWeek.indexOf(dayOfWeek);
    final currentDayIndex = daysOfWeek.indexOf(_getDayOfWeek(now));

    int daysToAdd = targetDayIndex - currentDayIndex;
    if (daysToAdd < 0) {
      daysToAdd += 7;
    }

    final targetDate = now.add(Duration(days: daysToAdd));
    return DateTime(targetDate.year, targetDate.month, targetDate.day, hour);
  }

  /// Get day of week as string
  String _getDayOfWeek(DateTime date) {
    const days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    return days[date.weekday - 1];
  }

  /// Get learning insights from scheduler
  Future<Map<String, dynamic>> getLearningInsights(String userId) async {
    try {
      // Get patterns
      final patterns = await _analyzeStudyPatterns(userId);

      // Get active plans
      final plans = await _studyPlanService.getActiveStudyPlans(userId);

      // Get interventions
      final interventions =
          await _interventionService.getActiveInterventions(userId);

      // Get analytics
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      return {
        'patterns': patterns,
        'hasActivePlan': plans.isNotEmpty,
        'activePlan': plans.isEmpty ? null : plans.first,
        'interventions': interventions,
        'performanceMetrics': metrics,
        'recommendations': _generateRecommendations(
          patterns: patterns,
          hasActivePlan: plans.isNotEmpty,
          interventions: interventions,
          metrics: metrics,
        ),
      };
    } catch (e) {
      Logger.error('Error getting learning insights: $e');
      return {};
    }
  }

  /// Generate personalized recommendations
  List<String> _generateRecommendations({
    required Map<String, dynamic> patterns,
    required bool hasActivePlan,
    required List<Intervention> interventions,
    required Map<String, dynamic> metrics,
  }) {
    final recommendations = <String>[];

    // Consistency recommendations
    final consistencyScore = patterns['consistencyScore'] ?? 0.0;
    if (consistencyScore < 0.5) {
      recommendations.add(
          'Try to study more consistently. Aim for at least 3 sessions per week.');
    }

    // Study plan recommendations
    if (!hasActivePlan) {
      recommendations.add(
          'Create a personalized study plan to stay organized and track progress.');
    }

    // Intervention recommendations
    if (interventions.isNotEmpty) {
      final highPriority =
          interventions.where((i) => i.priority == 'high').toList();
      if (highPriority.isNotEmpty) {
        recommendations.add(
            '⚠️ ${highPriority.length} high-priority action(s) need your attention.');
      }
    }

    // Performance recommendations
    final weakAreas = List<String>.from(metrics['weakAreas'] ?? []);
    if (weakAreas.isNotEmpty) {
      recommendations
          .add('Focus on improving: ${weakAreas.take(3).join(', ')}.');
    }

    // Study time recommendations
    final avgDuration = patterns['averageDuration'] ?? 45;
    if (avgDuration < 30) {
      recommendations
          .add('Try longer study sessions (45-60 mins) for better retention.');
    } else if (avgDuration > 90) {
      recommendations
          .add('Consider shorter sessions with breaks to avoid burnout.');
    }

    return recommendations;
  }
}
