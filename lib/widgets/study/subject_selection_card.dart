import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/course.dart';
import '../../theme/app_theme.dart';

/// Subject selection card for study screen
class SubjectSelectionCard extends StatelessWidget {
  const SubjectSelectionCard({
    super.key,
    required this.course,
    required this.onTap,
    this.onLongPress,
  });
  final Course course;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress != null
          ? () {
              HapticFeedback.heavyImpact();
              onLongPress!();
            }
          : null,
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
            // Subject Icon with delete hint
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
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
                // Long press hint icon
                if (onLongPress != null)
                  Icon(
                    Icons.more_vert,
                    color: AppTheme.textTertiary,
                    size: 16,
                  ),
              ],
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
