import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/lesson_progress_provider.dart';
import '../../theme/app_theme.dart';

/// Minimal progress indicator for flashcard sessions
/// Shows X/Y cards completed with a subtle progress bar
class LessonProgressIndicator extends StatelessWidget {
  const LessonProgressIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    // Try to get the provider, but don't fail if it's not available
    try {
      return Consumer<LessonProgressProvider>(
        builder: (context, progressProvider, child) {
          if (!progressProvider.isLessonInProgress) {
            return const SizedBox.shrink();
          }

          final percent = progressProvider.progressPercent;
          final completed = progressProvider.flashcardsCompleted;
          final total = progressProvider.totalFlashcards;
          final score = progressProvider.currentScore;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percent / 100,
                    backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getProgressColor(percent),
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 4),
                // Stats row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$completed/$total cards',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${score.toStringAsFixed(0)}% correct',
                      style: TextStyle(
                        fontSize: 12,
                        color: _getScoreColor(score),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      // Provider not available, return empty widget
      return const SizedBox.shrink();
    }
  }

  Color _getProgressColor(double percent) {
    if (percent >= 40) return AppTheme.successColor;
    if (percent >= 20) return Colors.orange;
    return Colors.grey;
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return AppTheme.successColor;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
}

/// Minimal recycling badge for flashcards
/// Shows if card is reused or a variation
class FlashcardRecyclingBadge extends StatelessWidget {
  const FlashcardRecyclingBadge({
    super.key,
    required this.flashcard,
  });

  final Map<String, dynamic> flashcard;

  @override
  Widget build(BuildContext context) {
    final isReused = flashcard['timesReused'] != null &&
        (flashcard['timesReused'] as int) > 0;
    final isVariation = flashcard['isVariation'] == true;

    if (!isReused && !isVariation) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isVariation
              ? Colors.purple.withValues(alpha: 0.9)
              : AppTheme.accentColor.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isVariation ? Icons.auto_awesome : Icons.recycling,
              size: 12,
              color: Colors.white,
            ),
            const SizedBox(width: 4),
            Text(
              isVariation
                  ? 'Variation #${flashcard['variationNumber'] ?? 1}'
                  : 'Reused',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple completion dialog shown after lesson
class LessonCompletionDialog extends StatelessWidget {
  const LessonCompletionDialog({
    super.key,
    required this.comprehensionScore,
    required this.flashcardsCompleted,
    required this.flashcardAccuracy,
    required this.onContinue,
  });

  final double comprehensionScore;
  final int flashcardsCompleted;
  final double flashcardAccuracy;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Celebration icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                comprehensionScore >= 4.0
                    ? Icons.celebration
                    : Icons.check_circle,
                size: 48,
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              'Lesson Complete!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            // Performance message
            Text(
              _getPerformanceMessage(comprehensionScore),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),

            // Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStat(
                  'Score',
                  '${comprehensionScore.toStringAsFixed(1)}/5.0',
                  Icons.star,
                ),
                _buildStat(
                  'Cards',
                  '$flashcardsCompleted',
                  Icons.style,
                ),
                _buildStat(
                  'Accuracy',
                  '${(flashcardAccuracy * 100).toStringAsFixed(0)}%',
                  Icons.check_circle_outline,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Continue button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.accentColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  String _getPerformanceMessage(double score) {
    if (score >= 4.5) return 'Outstanding! You\'ve mastered this material.';
    if (score >= 4.0) {
      return 'Great job! You\'re understanding the concepts well.';
    }
    if (score >= 3.0) return 'Good progress! Keep practicing to improve.';
    return 'Keep going! Review the material and try again.';
  }
}
