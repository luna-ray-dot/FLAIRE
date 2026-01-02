import 'package:flutter/material.dart';
import '../../models/course.dart';
import '../../theme/app_theme.dart';

/// Subject selection card for study screen
class SubjectSelectionCard extends StatelessWidget {
  const SubjectSelectionCard({
    super.key,
    required this.course,
    required this.onTap,
  });
  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingS), // Reduced padding
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // Prevent overflow
          children: [
            // Subject Icon
            Container(
              width: 40, // Reduced from 48
              height: 40, // Reduced from 48
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: const Icon(
                Icons.school,
                color: Colors.white,
                size: 20, // Reduced from 24
              ),
            ),

            const SizedBox(height: AppTheme.spacingXS), // Reduced spacing

            // Subject Title
            Flexible(
              child: Text(
                course.title,
                style:
                    AppTheme.headline6.copyWith(fontSize: 14), // Smaller text
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(height: 2), // Minimal spacing

            // Chapter Count
            Text(
              '${course.chapters.length} chapters',
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 11, // Smaller text
              ),
            ),

            const SizedBox(height: 4), // Reduced spacing

            // Difficulty Badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6, // Reduced
                vertical: 2, // Reduced
              ),
              decoration: BoxDecoration(
                color: _getDifficultyColor(course.difficulty)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
              child: Text(
                course.difficulty.toUpperCase(),
                style: AppTheme.labelSmall.copyWith(
                  color: _getDifficultyColor(course.difficulty),
                  fontWeight: FontWeight.bold,
                  fontSize: 9, // Smaller text
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return AppTheme.successColor;
      case 'intermediate':
        return AppTheme.warningColor;
      case 'advanced':
        return AppTheme.errorColor;
      default:
        return AppTheme.primaryColor;
    }
  }
}
