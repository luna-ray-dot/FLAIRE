import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/study_goal.dart';
import '../utils/logger.dart';

class StudyGoalsProvider with ChangeNotifier {
  List<StudyGoal> _goals = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<StudyGoal> get goals => _goals;
  List<StudyGoal> get activeGoals =>
      _goals.where((goal) => goal.isActive).toList();
  List<StudyGoal> get completedGoals =>
      _goals.where((goal) => goal.isCompleted).toList();
  List<StudyGoal> get overdueGoals =>
      _goals.where((goal) => goal.isOverdue).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load all goals for a user
  Future<void> loadGoals(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.info('Loading study goals for user: $userId');

      final goalsQuery = await FirebaseFirestore.instance
          .collection('study_goals')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      _goals =
          goalsQuery.docs.map((doc) => StudyGoal.fromFirestore(doc)).toList();
      notifyListeners();

      Logger.info('Loaded ${_goals.length} study goals');
    } catch (e) {
      _setError('Failed to load study goals: $e');
      Logger.error('Error loading study goals: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Create a new study goal
  Future<StudyGoal> createGoal({
    required String userId,
    required String title,
    required String description,
    required GoalType type,
    required GoalCategory category,
    required int targetValue,
    required DateTime startDate,
    required DateTime endDate,
    List<String>? tags,
    Map<String, dynamic>? metadata,
    bool isRecurring = false,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final goal = StudyGoal(
        id: 'goal_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        title: title,
        description: description,
        type: type,
        category: category,
        status: GoalStatus.active,
        targetValue: targetValue,
        currentValue: 0,
        startDate: startDate,
        endDate: endDate,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        tags: tags,
        metadata: metadata,
        isRecurring: isRecurring,
      );

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goal.id)
          .set(goal.toFirestore());

      _goals.add(goal);
      notifyListeners();

      Logger.info('Created study goal: ${goal.id}');
      return goal;
    } catch (e) {
      _setError('Failed to create study goal: $e');
      Logger.error('Error creating study goal: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Add an existing StudyGoal (used by settings CreateGoalDialog)
  Future<void> addGoal(StudyGoal goal) async {
    try {
      _setLoading(true);
      _clearError();

      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goal.id)
          .set(goal.toFirestore());

      _goals.add(goal);
      notifyListeners();
      Logger.info('Added study goal: ${goal.id}');
    } catch (e) {
      _setError('Failed to add study goal: $e');
      Logger.error('Error adding study goal: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Update an existing StudyGoal (used by settings CreateGoalDialog)
  Future<void> updateGoal(StudyGoal goal) async {
    try {
      final index = _goals.indexWhere((g) => g.id == goal.id);
      if (index == -1) return;

      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goal.id)
          .update(goal.toFirestore());

      _goals[index] = goal;
      notifyListeners();
      Logger.info('Updated study goal: ${goal.id}');
    } catch (e) {
      _setError('Failed to update study goal: $e');
      Logger.error('Error updating study goal: $e');
      rethrow;
    }
  }

  // Update goal progress
  Future<void> updateGoalProgress(String goalId, int newValue) async {
    try {
      final goalIndex = _goals.indexWhere((goal) => goal.id == goalId);
      if (goalIndex == -1) return;

      final goal = _goals[goalIndex];
      final updatedGoal = goal.copyWith(
        currentValue: newValue,
        status:
            newValue >= goal.targetValue ? GoalStatus.completed : goal.status,
        updatedAt: DateTime.now(),
      );

      // Update in Firestore
      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goalId)
          .update({
        'currentValue': newValue,
        'status': updatedGoal.status.toString(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      _goals[goalIndex] = updatedGoal;
      notifyListeners();

      Logger.info('Updated goal progress: $goalId -> $newValue');
    } catch (e) {
      _setError('Failed to update goal progress: $e');
      Logger.error('Error updating goal progress: $e');
    }
  }

  // Increment goal progress
  Future<void> incrementGoalProgress(String goalId, int increment) async {
    try {
      final goalIndex = _goals.indexWhere((goal) => goal.id == goalId);
      if (goalIndex == -1) return;

      final goal = _goals[goalIndex];
      final newValue = goal.currentValue + increment;
      await updateGoalProgress(goalId, newValue);
    } catch (e) {
      _setError('Failed to increment goal progress: $e');
      Logger.error('Error incrementing goal progress: $e');
    }
  }

  // Update goal status
  Future<void> updateGoalStatus(String goalId, GoalStatus status) async {
    try {
      final goalIndex = _goals.indexWhere((goal) => goal.id == goalId);
      if (goalIndex == -1) return;

      final goal = _goals[goalIndex];
      final updatedGoal = goal.copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );

      // Update in Firestore
      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goalId)
          .update({
        'status': status.toString(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      _goals[goalIndex] = updatedGoal;
      notifyListeners();

      Logger.info('Updated goal status: $goalId -> $status');
    } catch (e) {
      _setError('Failed to update goal status: $e');
      Logger.error('Error updating goal status: $e');
    }
  }

  // Delete a goal
  Future<void> deleteGoal(String goalId) async {
    try {
      // Delete from Firestore
      await FirebaseFirestore.instance
          .collection('study_goals')
          .doc(goalId)
          .delete();

      _goals.removeWhere((goal) => goal.id == goalId);
      notifyListeners();

      Logger.info('Deleted study goal: $goalId');
    } catch (e) {
      _setError('Failed to delete study goal: $e');
      Logger.error('Error deleting study goal: $e');
    }
  }

  // Get goals by category
  List<StudyGoal> getGoalsByCategory(GoalCategory category) {
    return _goals.where((goal) => goal.category == category).toList();
  }

  // Get goals by type
  List<StudyGoal> getGoalsByType(GoalType type) {
    return _goals.where((goal) => goal.type == type).toList();
  }

  // Get goals by status
  List<StudyGoal> getGoalsByStatus(GoalStatus status) {
    return _goals.where((goal) => goal.status == status).toList();
  }

  // Get today's goals
  List<StudyGoal> getTodaysGoals() {
    final today = DateTime.now();
    return _goals.where((goal) {
      return goal.isActive &&
          goal.startDate.isBefore(today) &&
          goal.endDate.isAfter(today);
    }).toList();
  }

  // Get this week's goals
  List<StudyGoal> getThisWeeksGoals() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return _goals.where((goal) {
      return goal.isActive &&
          goal.startDate.isBefore(endOfWeek) &&
          goal.endDate.isAfter(startOfWeek);
    }).toList();
  }

  // Get goals by date range
  List<StudyGoal> getGoalsByDateRange(DateTime startDate, DateTime endDate) {
    return _goals.where((goal) {
      return goal.startDate.isBefore(endDate) &&
          goal.endDate.isAfter(startDate);
    }).toList();
  }

  // Calculate overall progress
  double getOverallProgress() {
    if (_goals.isEmpty) return 0.0;

    final totalProgress = _goals.fold<double>(0.0, (total, goal) {
      return total + goal.progressPercentage;
    });

    return totalProgress / _goals.length;
  }

  // Get completion rate
  double getCompletionRate() {
    if (_goals.isEmpty) return 0.0;

    final completedCount = _goals.where((goal) => goal.isCompleted).length;
    return completedCount / _goals.length;
  }

  // Get average daily progress
  double getAverageDailyProgress() {
    if (_goals.isEmpty) return 0.0;

    final totalDailyProgress = _goals.fold<double>(0.0, (total, goal) {
      return total + goal.currentDailyAverage;
    });

    return totalDailyProgress / _goals.length;
  }

  // Auto-update goals based on study activity
  Future<void> updateGoalsFromStudyActivity({
    required String userId,
    required GoalCategory category,
    required int value,
  }) async {
    try {
      final relevantGoals = _goals.where((goal) {
        return goal.isActive &&
            goal.category == category &&
            goal.startDate.isBefore(DateTime.now()) &&
            goal.endDate.isAfter(DateTime.now());
      }).toList();

      for (final goal in relevantGoals) {
        await incrementGoalProgress(goal.id, value);
      }
    } catch (e) {
      Logger.error('Error updating goals from study activity: $e');
    }
  }

  // Create default goals for new users
  Future<void> createDefaultGoals(String userId) async {
    try {
      final now = DateTime.now();
      final endOfWeek = now.add(const Duration(days: 7));
      final endOfMonth = DateTime(now.year, now.month + 1, 0);

      // Daily study time goal
      await createGoal(
        userId: userId,
        title: 'Daily Study Time',
        description: 'Study for at least 30 minutes every day',
        type: GoalType.daily,
        category: GoalCategory.studyTime,
        targetValue: 30, // 30 minutes
        startDate: now,
        endDate: endOfWeek,
        tags: ['daily', 'study-time'],
      );

      // Weekly flashcard goal
      await createGoal(
        userId: userId,
        title: 'Weekly Flashcards',
        description: 'Review 50 flashcards this week',
        type: GoalType.weekly,
        category: GoalCategory.flashcards,
        targetValue: 50,
        startDate: now,
        endDate: endOfWeek,
        tags: ['weekly', 'flashcards'],
      );

      // Monthly battle goal
      await createGoal(
        userId: userId,
        title: 'Monthly Battles',
        description: 'Participate in 10 battles this month',
        type: GoalType.monthly,
        category: GoalCategory.battles,
        targetValue: 10,
        startDate: now,
        endDate: endOfMonth,
        tags: ['monthly', 'battles'],
      );

      Logger.info('Created default goals for user: $userId');
    } catch (e) {
      Logger.error('Error creating default goals: $e');
    }
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
