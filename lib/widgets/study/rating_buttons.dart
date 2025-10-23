import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Rating buttons for flashcard confidence levels
class RatingButtons extends StatelessWidget {

  const RatingButtons({
    super.key,
    required this.onRatingSelected,
    this.currentRating,
  });
  final Function(String) onRatingSelected;
  final String? currentRating;

  @override
  Widget build(BuildContext context) {
    final ratings = [
      {
        'value': 'again',
        'label': 'Again',
        'description': 'I didn\'t know this',
        'color': AppTheme.errorColor,
        'icon': Icons.refresh,
      },
      {
        'value': 'hard',
        'label': 'Hard',
        'description': 'I struggled with this',
        'color': AppTheme.warningColor,
        'icon': Icons.trending_down,
      },
      {
        'value': 'good',
        'label': 'Good',
        'description': 'I knew this well',
        'color': AppTheme.successColor,
        'icon': Icons.check_circle,
      },
      {
        'value': 'easy',
        'label': 'Easy',
        'description': 'This was too easy',
        'color': AppTheme.infoColor,
        'icon': Icons.trending_up,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        children: [
          const Text(
            'How well did you know this?',
            style: AppTheme.headline6,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingL),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppTheme.spacingM,
              mainAxisSpacing: AppTheme.spacingM,
              childAspectRatio: 1.5,
            ),
            itemCount: ratings.length,
            itemBuilder: (context, index) {
              final rating = ratings[index];
              final isSelected = currentRating == rating['value'];
              
              return GestureDetector(
                onTap: () => onRatingSelected(rating['value'] as String),
                child: AnimatedContainer(
                  duration: AppTheme.animationFast,
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (rating['color'] as Color).withValues(alpha: 0.1)
                        : AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    border: Border.all(
                      color: isSelected
                          ? rating['color'] as Color
                          : AppTheme.borderColor,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: (rating['color'] as Color).withValues(alpha: 0.2),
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Icon
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: (rating['color'] as Color).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: Icon(
                          rating['icon'] as IconData,
                          color: rating['color'] as Color,
                          size: 18,
                        ),
                      ),
                      
                      const SizedBox(height: AppTheme.spacingS),
                      
                      // Label
                      Text(
                        rating['label'] as String,
                        style: AppTheme.labelLarge.copyWith(
                          color: isSelected
                              ? rating['color'] as Color
                              : AppTheme.textPrimary,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      
                      const SizedBox(height: AppTheme.spacingXS),
                      
                      // Description
                      Text(
                        rating['description'] as String,
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
