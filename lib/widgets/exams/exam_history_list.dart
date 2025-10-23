import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam history list widget
class ExamHistoryList extends StatelessWidget {

  const ExamHistoryList({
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
    final score = exam['score'] as int? ?? 0;
    final totalQuestions = exam['totalQuestions'] as int? ?? 0;
    final percentage = totalQuestions > 0 ? (score / totalQuestions * 100) : 0.0;
    final grade = _getGrade(percentage);
    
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
                    color: _getGradeColor(grade).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  child: Icon(
                    _getGradeIcon(grade),
                    color: _getGradeColor(grade),
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTheme.headline6,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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
                    color: _getGradeColor(grade).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  ),
                  child: Text(
                    grade,
                    style: AppTheme.labelMedium.copyWith(
                      color: _getGradeColor(grade),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // Score Display
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: _getGradeColor(grade).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildScoreDetail('Score', '$score/$totalQuestions', Icons.quiz),
                  _buildScoreDetail('Percentage', '${percentage.toStringAsFixed(1)}%', Icons.percent),
                  _buildScoreDetail('Grade', grade, Icons.grade),
                ],
              ),
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // Date
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: AppTheme.textSecondary,
                  size: 16,
                ),
                const SizedBox(width: AppTheme.spacingS),
                Text(
                  'Completed on $date',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // View Results Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => onExamTap(exam),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _getGradeColor(grade),
                  side: BorderSide(color: _getGradeColor(grade)),
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
                child: const Text('View Results'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreDetail(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppTheme.textSecondary,
          size: 16,
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          value,
          style: AppTheme.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  String _getGrade(double percentage) {
    if (percentage >= 90) return 'A';
    if (percentage >= 80) return 'B';
    if (percentage >= 70) return 'C';
    if (percentage >= 60) return 'D';
    return 'F';
  }

  Color _getGradeColor(String grade) {
    switch (grade) {
      case 'A':
        return AppTheme.successColor;
      case 'B':
        return AppTheme.primaryColor;
      case 'C':
        return AppTheme.warningColor;
      case 'D':
        return AppTheme.warningColor;
      case 'F':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  IconData _getGradeIcon(String grade) {
    switch (grade) {
      case 'A':
        return Icons.star;
      case 'B':
        return Icons.thumb_up;
      case 'C':
        return Icons.check;
      case 'D':
        return Icons.warning;
      case 'F':
        return Icons.error;
      default:
        return Icons.help_outline;
    }
  }
}