import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// User Testing Framework
///
/// Provides tools for conducting user testing and collecting feedback
/// to validate UI/UX improvements
class UserTestingFramework {
  static const String _testResultsKey = 'user_test_results';
  static const String _testSessionsKey = 'user_test_sessions';

  /// Start a new user testing session
  static Future<void> startTestSession({
    required String testName,
    required String testDescription,
    required List<String> testTasks,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final session = UserTestSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      testName: testName,
      testDescription: testDescription,
      testTasks: testTasks,
      startTime: DateTime.now(),
      results: [],
    );

    final sessions = await getTestSessions();
    sessions.add(session);

    await prefs.setString(
        _testSessionsKey, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }

  /// Record a test result
  static Future<void> recordTestResult({
    required String sessionId,
    required String taskName,
    required bool completed,
    required int timeToComplete,
    required int difficultyRating,
    required String? feedback,
    required List<String> issues,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final sessions = await getTestSessions();

    final sessionIndex = sessions.indexWhere((s) => s.id == sessionId);
    if (sessionIndex != -1) {
      final result = UserTestResult(
        taskName: taskName,
        completed: completed,
        timeToComplete: timeToComplete,
        difficultyRating: difficultyRating,
        feedback: feedback,
        issues: issues,
        timestamp: DateTime.now(),
      );

      sessions[sessionIndex].results.add(result);

      await prefs.setString(_testSessionsKey,
          jsonEncode(sessions.map((s) => s.toJson()).toList()));
    }
  }

  /// Get all test sessions
  static Future<List<UserTestSession>> getTestSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionsJson = prefs.getString(_testSessionsKey);

    if (sessionsJson == null) return [];

    final sessionsList = jsonDecode(sessionsJson) as List;
    return sessionsList.map((s) => UserTestSession.fromJson(s)).toList();
  }

  /// Get test results for a specific session
  static Future<List<UserTestResult>> getTestResults(String sessionId) async {
    final sessions = await getTestSessions();
    final session = sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => throw Exception('Session not found'),
    );
    return session.results;
  }

  /// Calculate test session metrics
  static Future<UserTestMetrics> calculateMetrics(String sessionId) async {
    final results = await getTestResults(sessionId);

    if (results.isEmpty) {
      return UserTestMetrics(
        completionRate: 0.0,
        averageTime: 0,
        averageDifficulty: 0.0,
        totalIssues: 0,
        commonIssues: [],
      );
    }

    final completedTasks = results.where((r) => r.completed).length;
    final completionRate = completedTasks / results.length;

    final averageTime =
        results.map((r) => r.timeToComplete).reduce((a, b) => a + b) ~/
            results.length;

    final averageDifficulty =
        results.map((r) => r.difficultyRating).reduce((a, b) => a + b) /
            results.length;

    final allIssues = results.expand((r) => r.issues).toList();
    final issueCounts = <String, int>{};
    for (final issue in allIssues) {
      issueCounts[issue] = (issueCounts[issue] ?? 0) + 1;
    }

    final commonIssues = issueCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return UserTestMetrics(
      completionRate: completionRate,
      averageTime: averageTime,
      averageDifficulty: averageDifficulty,
      totalIssues: allIssues.length,
      commonIssues: commonIssues.take(5).map((e) => e.key).toList(),
    );
  }

  /// Export test results
  static Future<String> exportTestResults() async {
    final sessions = await getTestSessions();
    return jsonEncode(sessions.map((s) => s.toJson()).toList());
  }

  /// Clear all test data
  static Future<void> clearTestData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_testSessionsKey);
    await prefs.remove(_testResultsKey);
  }
}

/// User Test Session
class UserTestSession {
  final String id;
  final String testName;
  final String testDescription;
  final List<String> testTasks;
  final DateTime startTime;
  final List<UserTestResult> results;

  UserTestSession({
    required this.id,
    required this.testName,
    required this.testDescription,
    required this.testTasks,
    required this.startTime,
    required this.results,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'testName': testName,
      'testDescription': testDescription,
      'testTasks': testTasks,
      'startTime': startTime.toIso8601String(),
      'results': results.map((r) => r.toJson()).toList(),
    };
  }

  static UserTestSession fromJson(Map<String, dynamic> json) {
    return UserTestSession(
      id: json['id'],
      testName: json['testName'],
      testDescription: json['testDescription'],
      testTasks: List<String>.from(json['testTasks']),
      startTime: DateTime.parse(json['startTime']),
      results: (json['results'] as List)
          .map((r) => UserTestResult.fromJson(r))
          .toList(),
    );
  }
}

/// User Test Result
class UserTestResult {
  final String taskName;
  final bool completed;
  final int timeToComplete; // in seconds
  final int difficultyRating; // 1-5 scale
  final String? feedback;
  final List<String> issues;
  final DateTime timestamp;

  UserTestResult({
    required this.taskName,
    required this.completed,
    required this.timeToComplete,
    required this.difficultyRating,
    this.feedback,
    required this.issues,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'taskName': taskName,
      'completed': completed,
      'timeToComplete': timeToComplete,
      'difficultyRating': difficultyRating,
      'feedback': feedback,
      'issues': issues,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  static UserTestResult fromJson(Map<String, dynamic> json) {
    return UserTestResult(
      taskName: json['taskName'],
      completed: json['completed'],
      timeToComplete: json['timeToComplete'],
      difficultyRating: json['difficultyRating'],
      feedback: json['feedback'],
      issues: List<String>.from(json['issues']),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

/// User Test Metrics
class UserTestMetrics {
  final double completionRate;
  final int averageTime;
  final double averageDifficulty;
  final int totalIssues;
  final List<String> commonIssues;

  UserTestMetrics({
    required this.completionRate,
    required this.averageTime,
    required this.averageDifficulty,
    required this.totalIssues,
    required this.commonIssues,
  });
}

/// User Testing Widget
class UserTestingWidget extends StatefulWidget {
  final String testName;
  final String testDescription;
  final List<String> testTasks;
  final Widget child;

  const UserTestingWidget({
    super.key,
    required this.testName,
    required this.testDescription,
    required this.testTasks,
    required this.child,
  });

  @override
  State<UserTestingWidget> createState() => _UserTestingWidgetState();
}

class _UserTestingWidgetState extends State<UserTestingWidget> {
  String? _currentSessionId;
  int _currentTaskIndex = 0;
  DateTime? _taskStartTime;
  bool _isTestActive = false;

  @override
  void initState() {
    super.initState();
    _startTestSession();
  }

  Future<void> _startTestSession() async {
    await UserTestingFramework.startTestSession(
      testName: widget.testName,
      testDescription: widget.testDescription,
      testTasks: widget.testTasks,
    );

    final sessions = await UserTestingFramework.getTestSessions();
    final latestSession = sessions.last;
    setState(() {
      _currentSessionId = latestSession.id;
      _isTestActive = true;
    });
  }

  void _startTask() {
    setState(() {
      _taskStartTime = DateTime.now();
    });
  }

  void _completeTask({
    required bool completed,
    required int difficultyRating,
    String? feedback,
    List<String> issues = const [],
  }) {
    if (_currentSessionId == null || _taskStartTime == null) return;

    final timeToComplete = DateTime.now().difference(_taskStartTime!).inSeconds;

    UserTestingFramework.recordTestResult(
      sessionId: _currentSessionId!,
      taskName: widget.testTasks[_currentTaskIndex],
      completed: completed,
      timeToComplete: timeToComplete,
      difficultyRating: difficultyRating,
      feedback: feedback,
      issues: issues,
    );

    setState(() {
      _currentTaskIndex++;
      _taskStartTime = null;
    });

    if (_currentTaskIndex >= widget.testTasks.length) {
      _showTestCompleteDialog();
    }
  }

  void _showTestCompleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Test Complete'),
        content: const Text('Thank you for participating in the user test!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isTestActive = false;
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isTestActive && _currentTaskIndex < widget.testTasks.length)
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius:
                    BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'User Test: ${widget.testName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Task ${_currentTaskIndex + 1}/${widget.testTasks.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.testTasks[_currentTaskIndex],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () => _startTask(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryColor,
                        ),
                        child: const Text('Start Task'),
                      ),
                      ElevatedButton(
                        onPressed: () => _showTaskCompleteDialog(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryColor,
                        ),
                        child: const Text('Complete Task'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _showTaskCompleteDialog() {
    showDialog(
      context: context,
      builder: (context) => TaskCompleteDialog(
        onComplete: _completeTask,
      ),
    );
  }
}

/// Task Complete Dialog
class TaskCompleteDialog extends StatefulWidget {
  final Function({
    required bool completed,
    required int difficultyRating,
    String? feedback,
    List<String> issues,
  }) onComplete;

  const TaskCompleteDialog({
    super.key,
    required this.onComplete,
  });

  @override
  State<TaskCompleteDialog> createState() => _TaskCompleteDialogState();
}

class _TaskCompleteDialogState extends State<TaskCompleteDialog> {
  bool _completed = true;
  int _difficultyRating = 3;
  final TextEditingController _feedbackController = TextEditingController();
  final List<String> _selectedIssues = [];

  final List<String> _commonIssues = [
    'Confusing navigation',
    'Slow loading',
    'Hard to find features',
    'Poor visual design',
    'Accessibility issues',
    'Performance problems',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Task Complete'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Completion status
            Row(
              children: [
                Checkbox(
                  value: _completed,
                  onChanged: (value) =>
                      setState(() => _completed = value ?? true),
                ),
                const Text('Task completed successfully'),
              ],
            ),

            const SizedBox(height: 16),

            // Difficulty rating
            Text(
              'Difficulty Rating (1-5):',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () =>
                      setState(() => _difficultyRating = index + 1),
                  icon: Icon(
                    index < _difficultyRating ? Icons.star : Icons.star_border,
                    color: AppTheme.primaryColor,
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),

            // Issues
            Text(
              'Issues encountered:',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ..._commonIssues.map((issue) => CheckboxListTile(
                  title: Text(issue),
                  value: _selectedIssues.contains(issue),
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedIssues.add(issue);
                      } else {
                        _selectedIssues.remove(issue);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                )),

            const SizedBox(height: 16),

            // Feedback
            Text(
              'Additional feedback:',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter your feedback here...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onComplete(
              completed: _completed,
              difficultyRating: _difficultyRating,
              feedback: _feedbackController.text.isNotEmpty
                  ? _feedbackController.text
                  : null,
              issues: _selectedIssues,
            );
            Navigator.pop(context);
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }
}

/// Test Results Dashboard
class TestResultsDashboard extends StatefulWidget {
  const TestResultsDashboard({super.key});

  @override
  State<TestResultsDashboard> createState() => _TestResultsDashboardState();
}

class _TestResultsDashboardState extends State<TestResultsDashboard> {
  List<UserTestSession> _sessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final sessions = await UserTestingFramework.getTestSessions();
    setState(() {
      _sessions = sessions;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Test Results'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessions,
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportResults,
          ),
        ],
      ),
      body: _sessions.isEmpty
          ? const Center(
              child: Text('No test sessions found'),
            )
          : ListView.builder(
              itemCount: _sessions.length,
              itemBuilder: (context, index) {
                final session = _sessions[index];
                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ListTile(
                    title: Text(session.testName),
                    subtitle: Text(session.testDescription),
                    trailing: Text('${session.results.length} results'),
                    onTap: () => _showSessionDetails(session),
                  ),
                );
              },
            ),
    );
  }

  void _showSessionDetails(UserTestSession session) async {
    final metrics = await UserTestingFramework.calculateMetrics(session.id);

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(session.testName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Description: ${session.testDescription}'),
              const SizedBox(height: 16),
              Text(
                  'Completion Rate: ${(metrics.completionRate * 100).toStringAsFixed(1)}%'),
              Text('Average Time: ${metrics.averageTime}s'),
              Text(
                  'Average Difficulty: ${metrics.averageDifficulty.toStringAsFixed(1)}/5'),
              Text('Total Issues: ${metrics.totalIssues}'),
              if (metrics.commonIssues.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Common Issues:'),
                ...metrics.commonIssues.map((issue) => Text('• $issue')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _exportResults() async {
    await UserTestingFramework.exportTestResults();
    // In a real app, you would save this to a file or send it to a server
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Results exported successfully')),
      );
    }
  }
}
