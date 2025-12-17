/// INTEGRATION EXAMPLE: Dashboard with AnimatedProgressIndicator
///
/// This file demonstrates how to integrate the AnimatedProgressIndicator
/// into the dashboard screen to replace static progress bars.
///
/// Copy the relevant sections into lib/screens/dashboard/dashboard_screen.dart

import 'package:flutter/material.dart';
import '../../widgets/animated_progress_indicator.dart'; // ADD THIS IMPORT
import '../../services/progress_calculation_service.dart';

/// Example 1: Course Progress Card with Animated Progress
/// Location: dashboard_screen.dart, line ~400-500
Widget buildCourseProgressCard(String courseId, String courseName) {
  return StreamBuilder<CourseProgress>(
    stream: ProgressCalculationService().watchCourseProgress(
      userId: currentUserId,
      courseId: courseId,
    ),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Text(courseName, style: TextStyle(fontSize: 18)),
                SizedBox(height: 12),
                // Skeleton loader while loading
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final progress = snapshot.data!;

      return Card(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Course name header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      courseName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${(progress.overallPercentage).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),

              // REPLACE: Old static progress bar
              // LinearProgressIndicator(
              //   value: progress.overallPercentage / 100,
              //   backgroundColor: Colors.grey[300],
              // ),

              // NEW: Animated progress bar
              AnimatedProgressIndicator(
                value: progress.overallPercentage / 100,
                height: 8,
                showPercentage: false, // Already showing above
                animationDuration: Duration(milliseconds: 800),
                color: Colors.blue,
              ),

              SizedBox(height: 12),

              // Stats row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatChip(
                    icon: Icons.book_outlined,
                    label: 'Lessons',
                    value:
                        '${progress.completedLessons}/${progress.totalLessons}',
                  ),
                  _buildStatChip(
                    icon: Icons.style_outlined,
                    label: 'Flashcards',
                    value: '${progress.masteredFlashcards}',
                  ),
                  _buildStatChip(
                    icon: Icons.repeat,
                    label: 'Streak',
                    value: '${progress.reviewStreak}d',
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildStatChip({
  required IconData icon,
  required String label,
  required String value,
}) {
  return Column(
    children: [
      Icon(icon, size: 20, color: Colors.grey[600]),
      SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: Colors.grey[600],
        ),
      ),
    ],
  );
}

/// Example 2: Overall Study Progress Widget
/// Location: dashboard_screen.dart, line ~600-700
Widget buildOverallProgressWidget() {
  return StreamBuilder<Map<String, CourseProgress>>(
    stream: ProgressCalculationService().watchAllCoursesProgress(currentUserId),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return SizedBox();

      final allProgress = snapshot.data!.values.toList();
      if (allProgress.isEmpty) return SizedBox();

      // Calculate overall average
      final avgProgress = allProgress.fold<double>(
            0.0,
            (sum, progress) => sum + progress.overallPercentage,
          ) /
          allProgress.length;

      final totalLessons = allProgress.fold<int>(
        0,
        (sum, progress) => sum + progress.totalLessons,
      );

      final completedLessons = allProgress.fold<int>(
        0,
        (sum, progress) => sum + progress.completedLessons,
      );

      return Card(
        margin: EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.shade400, Colors.purple.shade400],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.school, color: Colors.white, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Overall Study Progress',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),

                // REPLACE: Old static progress
                // LinearProgressIndicator(
                //   value: avgProgress / 100,
                //   backgroundColor: Colors.white.withOpacity(0.3),
                //   valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                // ),

                // NEW: Animated circular progress
                Row(
                  children: [
                    AnimatedCircularProgressIndicator(
                      value: avgProgress / 100,
                      size: 100,
                      strokeWidth: 10,
                      color: Colors.white,
                      backgroundColor: Colors.white.withOpacity(0.3),
                      showPercentage: true,
                      percentageStyle: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${allProgress.length} Active Courses',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '$completedLessons / $totalLessons lessons',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Example 3: Weekly Goals Progress
/// Location: dashboard_screen.dart, line ~800-900
Widget buildWeeklyGoalsWidget() {
  // Assume you have weekly goal data
  final currentStudyMinutes = 240; // 4 hours this week
  final weeklyGoalMinutes = 420; // 7 hour goal
  final progress = currentStudyMinutes / weeklyGoalMinutes;

  return Card(
    margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flag_outlined, color: Colors.orange),
              SizedBox(width: 8),
              Text(
                'Weekly Goals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),

          // Study time goal
          Text(
            'Study Time',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          SizedBox(height: 8),

          // REPLACE: Old static progress
          // LinearProgressIndicator(
          //   value: progress,
          //   backgroundColor: Colors.grey[300],
          //   color: Colors.orange,
          // ),

          // NEW: Animated progress with stats
          AnimatedProgressIndicator(
            value: progress,
            height: 10,
            color: Colors.orange,
            showPercentage: false,
            animationDuration: Duration(milliseconds: 800),
          ),

          SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(currentStudyMinutes / 60).toStringAsFixed(1)} hrs',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                'Goal: ${(weeklyGoalMinutes / 60).toStringAsFixed(0)} hrs',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),

          SizedBox(height: 16),

          // Flashcard goal
          Text(
            'Flashcards Reviewed',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          SizedBox(height: 8),

          AnimatedProgressIndicator(
            value: 0.75, // 75/100 flashcards
            height: 10,
            color: Colors.green,
            showPercentage: false,
          ),

          SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '75 cards',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                'Goal: 100 cards',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Example 4: Integration in Main Dashboard Build Method
/// 
/// In your dashboard_screen.dart, inside the SliverList:
/// 
/// SliverList(
///   delegate: SliverChildListDelegate([
///     // ... existing widgets ...
///     
///     // Add after line ~450
///     buildOverallProgressWidget(),
///     
///     // Add after line ~550
///     buildWeeklyGoalsWidget(),
///     
///     // Replace course cards section (line ~650)
///     ...courses.map((course) => buildCourseProgressCard(
///       course.id,
///       course.name,
///     )).toList(),
///     
///     // ... rest of widgets ...
///   ]),
/// ),

/// INTEGRATION STEPS:
/// 
/// 1. Add import at top of dashboard_screen.dart:
///    import '../../widgets/animated_progress_indicator.dart';
/// 
/// 2. Find all LinearProgressIndicator widgets (use Cmd/Ctrl+F)
/// 
/// 3. Replace with AnimatedProgressIndicator:
///    - Keep the same `value` parameter
///    - Add `height: 8` (or your preferred height)
///    - Add `animationDuration: Duration(milliseconds: 800)`
///    - Optionally add `showPercentage: true`
/// 
/// 4. For circular progress, use AnimatedCircularProgressIndicator:
///    - Set `size: 100` (or your preferred size)
///    - Set `strokeWidth: 10`
///    - Keep same colors
/// 
/// 5. Test by:
///    - Complete a lesson → watch progress animate smoothly
///    - Switch between screens → no jitter on rebuild
///    - Rapid updates → verify 0.5% threshold prevents micro-animations

/// EXPECTED RESULT:
/// ✅ All progress bars animate smoothly over 800ms
/// ✅ No jarring jumps when progress updates
/// ✅ Professional polish matches top apps (Duolingo, Khan Academy)
/// ✅ Zero performance impact (animations are GPU-accelerated)
