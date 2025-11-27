import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/exam_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../models/exam.dart';

/// Upcoming exams card for dashboard
class UpcomingExamsCard extends StatelessWidget {
  const UpcomingExamsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ExamProvider>(
      builder: (context, examProvider, child) {
        final upcomingExams = examProvider.upcomingExams;

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          decoration: AppTheme.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.warningColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: const Icon(
                          Icons.quiz,
                          color: AppTheme.warningColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingM),
                      AppTheme.gradientText(
                        'Upcoming Exams',
                        style: AppTheme.headline5.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      // AppRouter.pushNamed(context, AppRouter.examsRoute);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Exams List
              if (upcomingExams.isEmpty)
                _buildEmptyState()
              else
                ...upcomingExams.take(3).map(
                      (exam) => _ExamItem(
                        exam: exam,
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
  });
  final Map<String, dynamic> exam;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = exam['title'] as String? ?? 'Untitled Exam';
    final subject = exam['subject'] as String? ?? 'General';
    final difficulty = exam['difficulty'] as String? ?? 'medium';
    final duration = exam['durationMinutes'] as int? ?? 60;
    // final scheduledDate = exam['scheduledDate'] as DateTime?;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: AppTheme.borderColor,
            ),
          ),
          child: Row(
            children: [
              // Exam Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getDifficultyColor(difficulty).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  Icons.quiz,
                  color: _getDifficultyColor(difficulty),
                  size: 24,
                ),
              ),

              const SizedBox(width: AppTheme.spacingM),

              // Exam Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
}
