import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';

/// Represents a study plan task
class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.description,
    required this.estimatedMinutes,
    required this.priority,
    required this.taskType,
    this.topic,
    this.resources = const [],
    this.isCompleted = false,
  });

  factory StudyTask.fromMap(Map<String, dynamic> map) {
    return StudyTask(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      estimatedMinutes: map['estimatedMinutes'] ?? 30,
      priority: map['priority'] ?? 'medium',
      taskType: map['taskType'] ?? 'study',
      topic: map['topic'],
      resources: List<String>.from(map['resources'] ?? []),
      isCompleted: map['isCompleted'] ?? false,
    );
  }

  final String id;
  final String title;
  final String description;
  final int estimatedMinutes;
  final String priority; // 'high', 'medium', 'low'
  final String taskType; // 'study', 'review', 'practice', 'battle', 'exam'
  final String? topic;
  final List<String> resources;
  final bool isCompleted;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'estimatedMinutes': estimatedMinutes,
      'priority': priority,
      'taskType': taskType,
      'topic': topic,
      'resources': resources,
      'isCompleted': isCompleted,
    };
  }
}

/// Represents a personalized study plan
class StudyPlan {
  const StudyPlan({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.goals,
    required this.weeklyHours,
    required this.dailyTasks,
    required this.subjects,
    this.isActive = true,
  });

  factory StudyPlan.fromMap(Map<String, dynamic> map) {
    return StudyPlan(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      goals: List<String>.from(map['goals'] ?? []),
      weeklyHours: map['weeklyHours'] ?? 10,
      dailyTasks: (map['dailyTasks'] as Map<String, dynamic>? ?? {}).map(
        (key, value) => MapEntry(
          key,
          (value as List).map((task) => StudyTask.fromMap(task)).toList(),
        ),
      ),
      subjects: List<String>.from(map['subjects'] ?? []),
      isActive: map['isActive'] ?? true,
    );
  }

  final String id;
  final String userId;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> goals;
  final int weeklyHours;
  final Map<String, List<StudyTask>> dailyTasks; // date -> tasks
  final List<String> subjects;
  final bool isActive;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'goals': goals,
      'weeklyHours': weeklyHours,
      'dailyTasks': dailyTasks.map(
        (key, value) => MapEntry(
          key,
          value.map((task) => task.toMap()).toList(),
        ),
      ),
      'subjects': subjects,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  int get tasksTotal {
    return dailyTasks.values.fold(0, (total, tasks) => total + tasks.length);
  }

  int get tasksCompleted {
    return dailyTasks.values.fold(
        0, (total, tasks) => total + tasks.where((t) => t.isCompleted).length);
  }

  double get progress {
    return tasksTotal > 0 ? tasksCompleted / tasksTotal : 0.0;
  }
}

/// Service for generating personalized study plans
class StudyPlanService {
  factory StudyPlanService() => _instance;
  StudyPlanService._internal();
  static final StudyPlanService _instance = StudyPlanService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();

  static const String _openaiBaseUrl = 'https://api.openai.com/v1';

  String? get _apiKey {
    try {
      return EnvironmentConfig.openAIApiKey;
    } catch (e) {
      return null;
    }
  }

  /// Generate a personalized study plan using AI
  Future<StudyPlan> generatePersonalizedStudyPlan({
    required String userId,
    required List<String> goals,
    required int dailyHoursAvailable,
    required List<String> subjects,
    List<Map<String, dynamic>>? upcomingExams,
    String? learningStyle,
  }) async {
    try {
      Logger.info('Generating personalized study plan for user: $userId');

      // Get user's performance data
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      final weakAreas = metrics['weakAreas'] as List<dynamic>? ?? [];
      final topicMetrics =
          metrics['topicMetrics'] as Map<String, dynamic>? ?? {};

      // Generate plan using AI
      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _generatePlanWithAI(
            userId: userId,
            goals: goals,
            dailyHours: dailyHoursAvailable,
            subjects: subjects,
            weakAreas: weakAreas.cast<String>(),
            topicMetrics: topicMetrics,
            upcomingExams: upcomingExams,
            learningStyle: learningStyle,
          );
        } catch (e) {
          Logger.warning('AI plan generation failed, using fallback: $e');
          return _generateFallbackPlan(
            userId: userId,
            goals: goals,
            dailyHours: dailyHoursAvailable,
            subjects: subjects,
            weakAreas: weakAreas.cast<String>(),
          );
        }
      } else {
        return _generateFallbackPlan(
          userId: userId,
          goals: goals,
          dailyHours: dailyHoursAvailable,
          subjects: subjects,
          weakAreas: weakAreas.cast<String>(),
        );
      }
    } catch (e) {
      Logger.error('Error generating study plan: $e');
      rethrow;
    }
  }

  /// Generate plan using OpenAI
  Future<StudyPlan> _generatePlanWithAI({
    required String userId,
    required List<String> goals,
    required int dailyHours,
    required List<String> subjects,
    required List<String> weakAreas,
    required Map<String, dynamic> topicMetrics,
    List<Map<String, dynamic>>? upcomingExams,
    String? learningStyle,
  }) async {
    final prompt = _buildStudyPlanPrompt(
      goals: goals,
      dailyHours: dailyHours,
      subjects: subjects,
      weakAreas: weakAreas,
      topicMetrics: topicMetrics,
      upcomingExams: upcomingExams,
      learningStyle: learningStyle,
    );

    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert educational planner. Create personalized, actionable study plans based on student goals, performance data, and available time.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 3000,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return _parseAIPlanResponse(content, userId, subjects);
    } else {
      throw Exception('OpenAI API error: ${response.statusCode}');
    }
  }

  String _buildStudyPlanPrompt({
    required List<String> goals,
    required int dailyHours,
    required List<String> subjects,
    required List<String> weakAreas,
    required Map<String, dynamic> topicMetrics,
    List<Map<String, dynamic>>? upcomingExams,
    String? learningStyle,
  }) {
    final weakAreasText = weakAreas.isEmpty
        ? 'No specific weak areas identified'
        : 'Weak areas: ${weakAreas.join(", ")}';

    final examsText = upcomingExams?.isEmpty ?? true
        ? 'No upcoming exams'
        : 'Upcoming exams: ${upcomingExams!.map((e) => '${e['subject']} on ${e['date']}').join(", ")}';

    return '''
Create a personalized weekly study plan with the following parameters:

**Student Goals:**
${goals.map((g) => '- $g').join('\n')}

**Available Time:** $dailyHours hours per day

**Subjects:** ${subjects.join(", ")}

**Performance Data:**
$weakAreasText

**Exams:** $examsText

**Learning Style:** ${learningStyle ?? 'Not specified'}

Generate a detailed 7-day study plan with:

1. Daily tasks with specific objectives
2. Time estimates for each task (realistic based on available time)
3. Task types: study (new content), review (past topics), practice (exercises), battle (competitive), exam (assessment)
4. Priority levels: high (urgent/important), medium (important), low (optional)
5. Variety to prevent burnout (mix of activities)
6. Focus on weak areas but don't neglect strong ones
7. Include breaks and rest days if needed

Format as JSON:
{
  "title": "Weekly Study Plan",
  "description": "Brief plan overview",
  "weeklyHours": $dailyHours * 7,
  "dailyTasks": {
    "monday": [
      {
        "title": "Task name",
        "description": "What to do",
        "estimatedMinutes": 45,
        "priority": "high",
        "taskType": "study",
        "topic": "Specific topic",
        "resources": ["resource1", "resource2"]
      }
    ],
    "tuesday": [...],
    // ... rest of week
  }
}

Make the plan:
- Realistic and achievable
- Progressive (build on previous days)
- Balanced across subjects
- Focused on improvement areas
- Motivating and clear
''';
  }

  StudyPlan _parseAIPlanResponse(
      String content, String userId, List<String> subjects) {
    try {
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}') + 1;

      if (jsonStart != -1 && jsonEnd != -1) {
        final jsonString = content.substring(jsonStart, jsonEnd);
        final Map<String, dynamic> parsed = jsonDecode(jsonString);

        final now = DateTime.now();
        final startDate = now;
        final endDate = now.add(const Duration(days: 7));

        // Parse daily tasks
        final dailyTasksRaw =
            parsed['dailyTasks'] as Map<String, dynamic>? ?? {};
        final dailyTasks = <String, List<StudyTask>>{};

        for (final entry in dailyTasksRaw.entries) {
          final day = entry.key;
          final tasks = (entry.value as List<dynamic>?)?.map((taskData) {
                final task = taskData as Map<String, dynamic>;
                return StudyTask(
                  id: 'task_${DateTime.now().millisecondsSinceEpoch}_$day',
                  title: task['title'] ?? 'Study Task',
                  description: task['description'] ?? '',
                  estimatedMinutes: task['estimatedMinutes'] ?? 30,
                  priority: task['priority'] ?? 'medium',
                  taskType: task['taskType'] ?? 'study',
                  topic: task['topic'],
                  resources: List<String>.from(task['resources'] ?? []),
                );
              }).toList() ??
              [];

          dailyTasks[day] = tasks;
        }

        return StudyPlan(
          id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
          userId: userId,
          title: parsed['title'] ?? 'Personalized Study Plan',
          description: parsed['description'] ?? '',
          startDate: startDate,
          endDate: endDate,
          goals: [], // Will be set by caller
          weeklyHours: parsed['weeklyHours'] ?? 0,
          dailyTasks: dailyTasks,
          subjects: subjects,
        );
      }
    } catch (e) {
      Logger.error('Error parsing AI plan response: $e');
    }

    // Fallback if parsing fails
    return _generateFallbackPlan(
      userId: userId,
      goals: [],
      dailyHours: 2,
      subjects: subjects,
      weakAreas: [],
    );
  }

  /// Generate a basic fallback plan without AI
  StudyPlan _generateFallbackPlan({
    required String userId,
    required List<String> goals,
    required int dailyHours,
    required List<String> subjects,
    required List<String> weakAreas,
  }) {
    final now = DateTime.now();
    final startDate = now;
    final endDate = now.add(const Duration(days: 7));

    final dailyTasks = <String, List<StudyTask>>{};
    final daysOfWeek = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];

    for (int i = 0; i < 7; i++) {
      final day = daysOfWeek[i];
      final tasks = <StudyTask>[];

      // Add weak area focus if any
      if (weakAreas.isNotEmpty && i < weakAreas.length) {
        tasks.add(StudyTask(
          id: 'task_${i}_1',
          title: 'Focus on ${weakAreas[i]}',
          description: 'Review and practice ${weakAreas[i]} concepts',
          estimatedMinutes: dailyHours * 30,
          priority: 'high',
          taskType: 'review',
          topic: weakAreas[i],
          resources: ['Study materials', 'Practice questions'],
        ));
      }

      // Add general study task
      if (subjects.isNotEmpty) {
        final subject = subjects[i % subjects.length];
        tasks.add(StudyTask(
          id: 'task_${i}_2',
          title: 'Study $subject',
          description: 'Continue learning $subject',
          estimatedMinutes: dailyHours * 30,
          priority: 'medium',
          taskType: 'study',
          topic: subject,
          resources: ['Textbook', 'Notes'],
        ));
      }

      dailyTasks[day] = tasks;
    }

    return StudyPlan(
      id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      title: 'Weekly Study Plan',
      description: 'Basic study plan focusing on your subjects',
      startDate: startDate,
      endDate: endDate,
      goals: goals,
      weeklyHours: dailyHours * 7,
      dailyTasks: dailyTasks,
      subjects: subjects,
    );
  }

  /// Save study plan to Firestore
  Future<StudyPlan> saveStudyPlan(StudyPlan plan) async {
    try {
      final docRef =
          await _firestore.collection('study_plans').add(plan.toMap());

      Logger.info('Study plan saved: ${docRef.id}');

      // Return plan with Firestore ID
      return StudyPlan(
        id: docRef.id,
        userId: plan.userId,
        title: plan.title,
        description: plan.description,
        startDate: plan.startDate,
        endDate: plan.endDate,
        goals: plan.goals,
        weeklyHours: plan.weeklyHours,
        dailyTasks: plan.dailyTasks,
        subjects: plan.subjects,
        isActive: plan.isActive,
      );
    } catch (e) {
      Logger.error('Error saving study plan: $e');
      rethrow;
    }
  }

  /// Get active study plans for a user
  Future<List<StudyPlan>> getActiveStudyPlans(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('study_plans')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => StudyPlan.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      Logger.error('Error getting active study plans: $e');
      return [];
    }
  }

  /// Mark task as completed
  Future<void> completeTask({
    required String planId,
    required String day,
    required String taskId,
  }) async {
    try {
      final doc = await _firestore.collection('study_plans').doc(planId).get();
      if (!doc.exists) return;

      final data = doc.data()!;
      final dailyTasks = data['dailyTasks'] as Map<String, dynamic>? ?? {};
      final dayTasks = dailyTasks[day] as List<dynamic>? ?? [];

      // Find and update the task
      for (int i = 0; i < dayTasks.length; i++) {
        final task = dayTasks[i] as Map<String, dynamic>;
        if (task['id'] == taskId) {
          task['isCompleted'] = true;
          break;
        }
      }

      // Save back to Firestore
      await _firestore.collection('study_plans').doc(planId).update({
        'dailyTasks.$day': dayTasks,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Task $taskId marked as completed');
    } catch (e) {
      Logger.error('Error completing task: $e');
    }
  }
}
