import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Onboarding question card widget
class OnboardingQuestionCard extends StatelessWidget {

  const OnboardingQuestionCard({
    super.key,
    required this.question,
    this.selectedAnswer,
    required this.onAnswerSelected,
  });
  final Map<String, dynamic> question;
  final String? selectedAnswer;
  final ValueChanged<String> onAnswerSelected;

  @override
  Widget build(BuildContext context) {
    final questionText = question['question'] as String;
    final options = question['options'] as List<String>;

    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Number and Text
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            decoration: AppTheme.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question ${_getQuestionNumber()}',
                  style: AppTheme.labelMedium.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  questionText,
                  style: AppTheme.headline6,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Answer Options
          Expanded(
            child: ListView.builder(
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = selectedAnswer == option;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
                  child: GestureDetector(
                    onTap: () => onAnswerSelected(option),
                    child: AnimatedContainer(
                      duration: AppTheme.animationFast,
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? AppTheme.primaryColor.withValues(alpha: 0.1)
                            : AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                        border: Border.all(
                          color: isSelected 
                              ? AppTheme.primaryColor
                              : AppTheme.borderColor,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          // Selection Indicator
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected 
                                    ? AppTheme.primaryColor
                                    : AppTheme.borderColor,
                                width: 2,
                              ),
                              color: isSelected 
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          
                          const SizedBox(width: AppTheme.spacingM),
                          
                          // Option Text
                          Expanded(
                            child: Text(
                              option,
                              style: AppTheme.bodyLarge.copyWith(
                                color: isSelected 
                                    ? AppTheme.primaryColor
                                    : AppTheme.textPrimary,
                                fontWeight: isSelected 
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  int _getQuestionNumber() {
    // This would need to be passed from the parent widget
    // For now, we'll use a placeholder
    return 1;
  }
}
