import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/flashcard_session.dart';
import '../../theme/app_theme.dart';
import '../../services/sound_service.dart';

/// Flashcard widget with flip animation
class FlashcardWidget extends StatelessWidget {
  const FlashcardWidget({
    super.key,
    required this.flashcard,
    required this.showAnswer,
    required this.flipAnimation,
    required this.onTap,
  });
  final Flashcard flashcard;
  final bool showAnswer;
  final Animation<double> flipAnimation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
        label: showAnswer
            ? 'Flashcard answer: ${flashcard.answer}'
            : 'Flashcard question: ${flashcard.question}',
        hint: 'Tap to ${showAnswer ? 'show question' : 'show answer'}',
        button: true,
        child: GestureDetector(
          onTap: () async {
            // Play sound effect and haptic feedback based on current state
            if (showAnswer) {
              await SoundService().playCardFlipBack();
            } else {
              await SoundService().playCardFlip();
            }
            onTap();
          },
          child: AnimatedBuilder(
            animation: flipAnimation,
            builder: (context, child) {
              final isShowingFront = flipAnimation.value < 0.5;
              final frontRotation = flipAnimation.value;
              final backRotation = flipAnimation.value - 1.0;

              return Stack(
                children: [
                  // Front of card (Question)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(frontRotation * 3.14159),
                    child: _buildCardSide(
                      content: flashcard.question,
                      isQuestion: true,
                      isVisible: isShowingFront,
                    ),
                  ),
                  // Back of card (Answer)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(backRotation * 3.14159),
                    child: _buildCardSide(
                      content: flashcard.answer,
                      isQuestion: false,
                      isVisible: !isShowingFront,
                    ),
                  ),
                ],
              );
            },
          ),
        ));
  }

  Widget _buildCardSide({
    required String content,
    required bool isQuestion,
    required bool isVisible,
  }) {
    return Container(
      width: double.infinity,
      height: 400, // Increased height to accommodate diagrams
      decoration: BoxDecoration(
        color: isQuestion ? AppTheme.surfaceColor : AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: isQuestion ? AppTheme.borderColor : AppTheme.primaryColor,
          width: 2,
        ),
      ),
      child: isVisible
          ? Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Card Type Indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingM,
                      vertical: AppTheme.spacingS,
                    ),
                    decoration: BoxDecoration(
                      color: isQuestion
                          ? AppTheme.primaryColor.withValues(alpha: 0.1)
                          : Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isQuestion
                              ? Icons.help_outline
                              : Icons.lightbulb_outline,
                          size: 16,
                          color:
                              isQuestion ? AppTheme.primaryColor : Colors.white,
                        ),
                        const SizedBox(width: AppTheme.spacingS),
                        Text(
                          isQuestion ? 'QUESTION' : 'ANSWER',
                          style: AppTheme.labelSmall.copyWith(
                            color: isQuestion
                                ? AppTheme.primaryColor
                                : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),

                  // Diagram Display (if available and showing question)
                  if (isQuestion &&
                      flashcard.diagramData != null &&
                      flashcard.diagramData!.isNotEmpty) ...[
                    _buildDiagramDisplay(),
                    const SizedBox(height: AppTheme.spacingM),
                  ],

                  // Content
                  Expanded(
                    child: Center(
                      child: Text(
                        content,
                        style: (isQuestion
                            ? AppTheme.headline6
                            : AppTheme.headline6.copyWith(
                                color: Colors.white,
                              )),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),

                  // Difficulty Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingM,
                      vertical: AppTheme.spacingS,
                    ),
                    decoration: BoxDecoration(
                      color:
                          _getDifficultyColor(flashcard.difficulty).withValues(
                        alpha: isQuestion ? 0.1 : 0.2,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: Text(
                      flashcard.difficulty.toUpperCase(),
                      style: AppTheme.labelSmall.copyWith(
                        color: isQuestion
                            ? _getDifficultyColor(flashcard.difficulty)
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (isQuestion) ...[
                    const SizedBox(height: AppTheme.spacingM),
                    Text(
                      'Tap to reveal answer',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textTertiary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  /// Build diagram display widget for Imagen 3 generated images
  Widget _buildDiagramDisplay() {
    try {
      final imageBytes = base64Decode(flashcard.diagramData!);
      return Container(
        constraints: const BoxConstraints(
          maxHeight: 150,
          maxWidth: double.infinity,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Image.memory(
            imageBytes,
            fit: BoxFit.contain,
            semanticLabel: flashcard.diagramPrompt ?? 'Educational diagram',
          ),
        ),
      );
    } catch (e) {
      // If decoding fails, don't show anything
      return const SizedBox.shrink();
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppTheme.successColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'hard':
        return AppTheme.errorColor;
      default:
        return AppTheme.primaryColor;
    }
  }
}
