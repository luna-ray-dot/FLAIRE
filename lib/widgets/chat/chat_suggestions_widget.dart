import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Chat suggestions widget
class ChatSuggestionsWidget extends StatelessWidget {

  const ChatSuggestionsWidget({
    super.key,
    required this.onSuggestionTap,
  });
  final Function(String) onSuggestionTap;

  @override
  Widget build(BuildContext context) {
    final suggestions = [
      {
        'title': 'Study Help',
        'description': 'Get help with your studies',
        'icon': Icons.school,
        'color': AppTheme.primaryColor,
        'suggestions': [
          'Help me understand this concept',
          'Create flashcards for this topic',
          'Explain this in simple terms',
          'Give me study tips',
        ],
      },
      {
        'title': 'Practice Questions',
        'description': 'Test your knowledge',
        'icon': Icons.quiz,
        'color': AppTheme.secondaryColor,
        'suggestions': [
          'Create a quiz for me',
          'Test my knowledge on this topic',
          'Give me practice problems',
          'Create an exam',
        ],
      },
      {
        'title': 'Learning Support',
        'description': 'Get personalized help',
        'icon': Icons.lightbulb,
        'color': AppTheme.successColor,
        'suggestions': [
          'How can I improve my learning?',
          'What should I focus on?',
          'Give me learning strategies',
          'Help me stay motivated',
        ],
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Message
          Center(
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  ),
                  child: const Icon(
                    Icons.smart_toy,
                    color: AppTheme.primaryColor,
                    size: 40,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingL),
                Text(
                  'Welcome to AI Tutor!',
                  style: AppTheme.headline4.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  'I\'m here to help you learn and succeed. Ask me anything or try one of the suggestions below.',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacingXL),

          // Suggestions
          ...suggestions.map((category) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingL),
              child: _buildSuggestionCategory(category),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSuggestionCategory(Map<String, dynamic> category) {
    final title = category['title'] as String;
    final description = category['description'] as String;
    final icon = category['icon'] as IconData;
    final color = category['color'] as Color;
    final suggestions = category['suggestions'] as List<String>;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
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
                    ),
                    const SizedBox(height: AppTheme.spacingXS),
                    Text(
                      description,
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingL),

          // Suggestions
          ...suggestions.map((suggestion) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
              child: InkWell(
                onTap: () => onSuggestionTap(suggestion),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    border: Border.all(
                      color: color.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_forward_ios,
                        color: color,
                        size: 16,
                      ),
                      const SizedBox(width: AppTheme.spacingS),
                      Expanded(
                        child: Text(
                          suggestion,
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
