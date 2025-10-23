import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Failed questions card widget
class FailedQuestionsCard extends StatelessWidget {

  const FailedQuestionsCard({
    super.key,
    required this.failedQuestions,
    required this.onReviewTap,
  });
  final List<dynamic> failedQuestions;
  final VoidCallback onReviewTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Failed Questions',
                style: AppTheme.headline5,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM,
                  vertical: AppTheme.spacingS,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
                child: Text(
                  '${failedQuestions.length}',
                  style: AppTheme.labelLarge.copyWith(
                    color: AppTheme.errorColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Review these questions to improve your understanding.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Failed Questions List
          ...failedQuestions.take(3).map((question) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
              child: _buildFailedQuestionItem(question),
            );
          }),
          
          if (failedQuestions.length > 3) ...[
            const SizedBox(height: AppTheme.spacingM),
            Text(
              '... and ${failedQuestions.length - 3} more questions',
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textTertiary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Review Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onReviewTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.warningColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
              ),
              child: const Text('Review Failed Questions'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailedQuestionItem(dynamic question) {
    final questionText = question['question'] as String? ?? 'Question text not available';
    final topic = question['topic'] as String? ?? 'Unknown Topic';
    final concept = question['concept'] as String? ?? 'Unknown Concept';
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.errorColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Error Icon
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: const Icon(
              Icons.error_outline,
              color: AppTheme.errorColor,
              size: 18,
            ),
          ),
          
          const SizedBox(width: AppTheme.spacingM),
          
          // Question Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  questionText,
                  style: AppTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingS,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                      child: Text(
                        topic,
                        style: AppTheme.labelSmall.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingS,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                      child: Text(
                        concept,
                        style: AppTheme.labelSmall.copyWith(
                          color: AppTheme.secondaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
