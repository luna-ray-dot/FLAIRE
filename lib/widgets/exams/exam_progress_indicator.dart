import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam progress indicator widget
class ExamProgressIndicator extends StatelessWidget {

  const ExamProgressIndicator({
    super.key,
    required this.currentIndex,
    required this.totalQuestions,
    required this.answers,
  });
  final int currentIndex;
  final int totalQuestions;
  final Map<String, dynamic> answers;

  @override
  Widget build(BuildContext context) {
    final progress = (currentIndex + 1) / totalQuestions;
    final answeredCount = answers.length;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          // Progress Bar
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  minHeight: 8,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: AppTheme.labelLarge.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Question Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentIndex + 1} of $totalQuestions',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                '$answeredCount answered',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}