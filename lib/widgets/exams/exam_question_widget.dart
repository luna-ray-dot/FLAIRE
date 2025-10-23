import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam question widget
class ExamQuestionWidget extends StatelessWidget {

  const ExamQuestionWidget({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.selectedAnswer,
    required this.onAnswerSelected,
  });
  final Map<String, dynamic> question;
  final int questionNumber;
  final dynamic selectedAnswer;
  final Function(dynamic) onAnswerSelected;

  @override
  Widget build(BuildContext context) {
    final questionText = question['question'] as String? ?? 'Question text not available';
    final options = question['options'] as List<dynamic>? ?? [];
    final questionType = question['type'] as String? ?? 'multiple_choice';
    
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
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Center(
                  child: Text(
                    questionNumber.toString(),
                    style: const TextStyle(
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
                  'Question $questionNumber',
                  style: AppTheme.headline6,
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
          if (questionType == 'multiple_choice') ...[
            ...options.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value;
              final optionText = option['text'] as String? ?? 'Option ${index + 1}';
              final optionValue = option['value'] as String? ?? index.toString();
              
              return _buildMultipleChoiceOption(
                optionText,
                optionValue,
                index,
              );
            }),
          ] else if (questionType == 'true_false') ...[
            _buildTrueFalseOption(true),
            _buildTrueFalseOption(false),
          ] else if (questionType == 'fill_blank') ...[
            _buildFillBlankInput(),
          ],
        ],
      ),
    );
  }

  Widget _buildMultipleChoiceOption(String text, String value, int index) {
    final isSelected = selectedAnswer == value;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: InkWell(
        onTap: () => onAnswerSelected(value),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: isSelected 
                ? AppTheme.primaryColor.withValues(alpha: 0.1)
                : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: isSelected 
                  ? AppTheme.primaryColor
                  : AppTheme.borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected 
                      ? AppTheme.primaryColor
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected 
                        ? AppTheme.primaryColor
                        : AppTheme.borderColor,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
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
                    color: isSelected 
                        ? AppTheme.primaryColor
                        : AppTheme.textPrimary,
                    fontWeight: isSelected 
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrueFalseOption(bool value) {
    final isSelected = selectedAnswer == value;
    final text = value ? 'True' : 'False';
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: InkWell(
        onTap: () => onAnswerSelected(value),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: isSelected 
                ? AppTheme.primaryColor.withValues(alpha: 0.1)
                : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: isSelected 
                  ? AppTheme.primaryColor
                  : AppTheme.borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected 
                      ? AppTheme.primaryColor
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected 
                        ? AppTheme.primaryColor
                        : AppTheme.borderColor,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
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
                    color: isSelected 
                        ? AppTheme.primaryColor
                        : AppTheme.textPrimary,
                    fontWeight: isSelected 
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFillBlankInput() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.borderColor,
        ),
      ),
      child: TextField(
        onChanged: (value) => onAnswerSelected(value),
        decoration: const InputDecoration(
          hintText: 'Enter your answer here...',
          border: InputBorder.none,
        ),
        style: AppTheme.bodyMedium,
      ),
    );
  }
}