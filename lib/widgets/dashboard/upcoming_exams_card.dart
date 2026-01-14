import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/exam_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../models/exam.dart';

/// Upcoming exams card for dashboard
///
/// Displays both:
/// - Regular exams from ExamProvider
/// - Saturday weekly exams from TimetableProvider
class UpcomingExamsCard extends StatelessWidget {
  const UpcomingExamsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ExamProvider, TimetableProvider>(
      builder: (context, examProvider, timetableProvider, child) {
        final regularExams = examProvider.upcomingExams;
        final saturdayExams = timetableProvider.getUpcomingSaturdayExams();

        // Combine and sort by date
        final allExams = <Map<String, dynamic>>[
          ...regularExams,
          ...saturdayExams,
        ];

        // Sort by start time
        allExams.sort((a, b) {
          final aTime = _parseDateTime(a['startTime'] ?? a['scheduledDate']);
          final bTime = _parseDateTime(b['startTime'] ?? b['scheduledDate']);
          if (aTime == null || bTime == null) return 0;
          return aTime.compareTo(bTime);
        });

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          decoration: AppTheme.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with day type indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: timetableProvider.isExamDay
                              ? AppTheme.errorColor.withValues(alpha: 0.2)
                              : AppTheme.warningColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: Icon(
                          Icons.quiz,
                          color: timetableProvider.isExamDay
                              ? AppTheme.errorColor
                              : AppTheme.warningColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingM),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppTheme.gradientText(
                            'Upcoming Exams',
                            style: AppTheme.headline5.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (timetableProvider.isExamDay)
                            Text(
                              '📝 TODAY IS EXAM DAY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.errorColor,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.timetableRoute);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Exams List
              if (allExams.isEmpty)
                _buildEmptyState()
              else
                ...allExams.take(3).map(
                      (exam) => _ExamItem(
                        exam: exam,
                        isSaturdayExam: exam['isSaturdayExam'] == true,
                        onTap: () {
                          // ALL exams are proctored - route to proctored screen
                          final examObj = Exam.fromMap(exam);
                          AppRouter.pushNamed(
                            context,
                            AppRouter.proctoredExamRoute,
                            arguments: {'exam': examObj},
                          );
                        },
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.borderColor,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.quiz_outlined,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No upcoming exams',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Take some practice exams to improve your skills',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingM),
          ElevatedButton(
            onPressed: () {
              // AppRouter.pushNamed(context, AppRouter.examsRoute);
            },
            child: const Text('Take Practice Exam'),
          ),
        ],
      ),
    );
  }
}

/// Individual exam item
class _ExamItem extends StatelessWidget {
  const _ExamItem({
    required this.exam,
    required this.onTap,
    this.isSaturdayExam = false,
  });
  final Map<String, dynamic> exam;
  final VoidCallback onTap;
  final bool isSaturdayExam;

  @override
  Widget build(BuildContext context) {
    final title = exam['title'] as String? ?? 'Untitled Exam';
    final subject = exam['subject'] as String? ?? 'General';
    final difficulty = exam['difficulty'] as String? ?? 'medium';
    final duration = exam['durationMinutes'] as int? ??
        (exam['duration'] as int? ?? 90); // Saturday exams are 90 min
    final startTime = _parseStartTime(exam);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            // InkWell cooperates with Flutter's gesture arena better than a bare
            // GestureDetector for taps inside a vertical scroll view.
            onTap: onTap,
            splashColor: AppTheme.primaryColor.withValues(alpha: 0.10),
            highlightColor: AppTheme.primaryColor.withValues(alpha: 0.05),
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: isSaturdayExam
                    ? AppTheme.errorColor.withValues(alpha: 0.05)
                    : AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                border: Border.all(
                  color: isSaturdayExam
                      ? AppTheme.errorColor.withValues(alpha: 0.3)
                      : AppTheme.borderColor,
                ),
              ),
              child: Row(
                children: [
                  // Exam Icon with Saturday badge
                  Stack(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(difficulty)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: Icon(
                          isSaturdayExam ? Icons.event_note : Icons.quiz,
                          color: _getDifficultyColor(difficulty),
                          size: 24,
                        ),
                      ),
                      if (isSaturdayExam)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppTheme.errorColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'SAT',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(width: AppTheme.spacingM),

                  // Exam Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: AppTheme.labelLarge.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isSaturdayExam)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorColor
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Weekly Exam',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.errorColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingXS),
                        Text(
                          subject,
                          style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingXS),
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 14,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(width: AppTheme.spacingXS),
                            Text(
                              '${duration}min',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                            if (startTime != null) ...[
                              const SizedBox(width: AppTheme.spacingM),
                              const Icon(
                                Icons.schedule,
                                size: 14,
                                color: AppTheme.textTertiary,
                              ),
                              const SizedBox(width: AppTheme.spacingXS),
                              Text(
                                _formatTime(startTime),
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.textTertiary,
                                ),
                              ),
                            ],
                            const SizedBox(width: AppTheme.spacingM),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingS,
                                vertical: AppTheme.spacingXS,
                              ),
                              decoration: BoxDecoration(
                                color: _getDifficultyColor(difficulty)
                                    .withValues(alpha: 0.1),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusS),
                              ),
                              child: Text(
                                difficulty.toUpperCase(),
                                style: AppTheme.labelSmall.copyWith(
                                  color: _getDifficultyColor(difficulty),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Action Button
                  IconButton(
                    onPressed: onTap,
                    icon: const Icon(
                      Icons.play_arrow,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppTheme.successColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'hard':
        return AppTheme.errorColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  DateTime? _parseStartTime(Map<String, dynamic> exam) {
    final startTime = exam['startTime'];
    if (startTime == null) return null;
    if (startTime is DateTime) return startTime;
    if (startTime is String) {
      try {
        return DateTime.parse(startTime);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
