import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Failed question card widget for review
class FailedQuestionCard extends StatelessWidget {

  const FailedQuestionCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.userAnswer,
    required this.onAnswerChanged,
  });
  final Map<String, dynamic> question;
  final int questionNumber;
  final String? userAnswer;
  final Function(String) onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    final questionText = question['question'] as String? ?? 'Question text not available';
    final options = question['options'] as List<dynamic>? ?? [];
    final correctAnswer = question['correctAnswer'] as String? ?? '';
    final explanation = question['explanation'] as String? ?? 'No explanation available';
    final topic = question['topic'] as String? ?? 'Unknown Topic';
    final concept = question['concept'] as String? ?? 'Unknown Concept';
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Header
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.errorColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Center(
                  child: Text(
                    '!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: Text(
                  'Failed Question $questionNumber',
                  style: AppTheme.headline6,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Topic and Concept Tags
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
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Question Text
          Text(
            questionText,
            style: AppTheme.bodyLarge.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Answer Options
          ...options.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            final optionText = option['text'] as String? ?? 'Option ${index + 1}';
            final optionValue = option['value'] as String? ?? index.toString();
            
            return _buildAnswerOption(
              optionText,
              optionValue,
              index,
              correctAnswer,
            );
          }),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Explanation Section
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.successColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: AppTheme.successColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Text(
                      'Explanation',
                      style: AppTheme.bodyLarge.copyWith(
                        color: AppTheme.successColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  explanation,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Review Answer Section
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Review Answer:',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                TextField(
                  onChanged: onAnswerChanged,
                  controller: TextEditingController(text: userAnswer ?? ''),
                  decoration: const InputDecoration(
                    hintText: 'Enter your corrected answer...',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(AppTheme.spacingM),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerOption(String text, String value, int index, String correctAnswer) {
    final isCorrect = value == correctAnswer;
    final isSelected = userAnswer == value;
    
    Color optionColor;
    IconData? optionIcon;
    
    if (isCorrect) {
      optionColor = AppTheme.successColor;
      optionIcon = Icons.check_circle;
    } else if (isSelected) {
      optionColor = AppTheme.errorColor;
      optionIcon = Icons.cancel;
    } else {
      optionColor = AppTheme.textSecondary;
    }
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: optionColor.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: optionColor.withValues(alpha: 0.3),
            width: isCorrect || isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCorrect || isSelected ? optionColor : Colors.transparent,
                border: Border.all(
                  color: optionColor,
                  width: 2,
                ),
              ),
              child: optionIcon != null
                  ? Icon(
                      optionIcon,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Text(
                text,
                style: AppTheme.bodyMedium.copyWith(
                  color: optionColor,
                  fontWeight: isCorrect || isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isCorrect)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingS,
                  vertical: AppTheme.spacingXS,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusS),
                ),
                child: const Text(
                  'CORRECT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
