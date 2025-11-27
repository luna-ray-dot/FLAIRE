import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Upcoming exams list widget
class UpcomingExamsList extends StatelessWidget {
  const UpcomingExamsList({
    super.key,
    required this.exams,
    required this.onExamTap,
  });
  final List<Map<String, dynamic>> exams;
  final Function(Map<String, dynamic>) onExamTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      itemCount: exams.length,
      itemBuilder: (context, index) {
        final exam = exams[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
          child: _buildExamCard(exam),
        );
      },
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    final title = exam['title'] as String? ?? 'Untitled Exam';
    final subject = exam['subject'] as String? ?? 'Unknown Subject';
    final date = exam['date'] as String? ?? 'No date set';
    final time = exam['time'] as String? ?? 'No time set';
    final duration = exam['duration'] as int? ?? 60;
    final questionCount = exam['questionCount'] as int? ?? 0;
    final difficulty = exam['difficulty'] as String? ?? 'medium';
    // ALL exams are proctored - always show proctored indicator
    const isProctored = true;

    return InkWell(
      onTap: () => onExamTap(exam),
      borderRadius: BorderRadius.circular(AppTheme.radiusL),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        decoration: AppTheme.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    // ALL exams are proctored - use warning color
                    color: AppTheme.warningColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  child: const Icon(
                    Icons.videocam, // Camera icon for proctored
                    color: AppTheme.warningColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: AppTheme.headline6,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // ALL exams are proctored - always show badge
                          if (isProctored) ...[
                            const SizedBox(width: AppTheme.spacingS),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingS,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.warningColor
                                    .withValues(alpha: 0.1),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusS),
                                border: Border.all(
                                  color: AppTheme.warningColor
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.shield,
                                    size: 12,
                                    color: AppTheme.warningColor,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    'PROCTORED',
                                    style: AppTheme.labelSmall.copyWith(
                                      color: AppTheme.warningColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingXS),
                      Text(
                        subject,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingM,
                    vertical: AppTheme.spacingS,
                  ),
                  decoration: BoxDecoration(
                    color:
                        _getDifficultyColor(difficulty).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  ),
                  child: Text(
                    difficulty.toUpperCase(),
                    style: AppTheme.labelMedium.copyWith(
                      color: _getDifficultyColor(difficulty),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Date and Time
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingS),
                  Text(
                    '$date at $time',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Exam Details
            Row(
              children: [
                Expanded(
                  child: _buildExamDetail(
                    Icons.quiz_outlined,
                    '$questionCount Questions',
                    AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: _buildExamDetail(
                    Icons.timer_outlined,
                    '${duration}m',
                    AppTheme.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Start Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => onExamTap(exam),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
                child: const Text('Start Exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamDetail(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 16,
        ),
        const SizedBox(width: AppTheme.spacingS),
        Expanded(
          child: Text(
            text,
            style: AppTheme.bodySmall.copyWith(
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
        return AppTheme.textSecondary;
    }
  }
}
