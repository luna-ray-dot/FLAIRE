import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/flashcard_session.dart';
import '../../theme/app_theme.dart';
import '../../services/sound_service.dart';
import '../latex_renderer.dart';
import 'image_occlusion_widget.dart';

/// Flashcard widget with flip animation - Concept-Test Format (LEARN-THEN-TEST)
/// FRONT (LEARNING PHASE): Shows concept notes and study material
/// BACK (TESTING PHASE): Shows question with multiple choice options
class FlashcardWidget extends StatelessWidget {
  const FlashcardWidget({
    super.key,
    required this.flashcard,
    required this.showAnswer,
    required this.flipAnimation,
    required this.onTap,
    this.onOptionSelected,
  });
  final Flashcard flashcard;
  final bool showAnswer;
  final Animation<double> flipAnimation;
  final VoidCallback onTap;
  final void Function(int optionIndex)? onOptionSelected;

  @override
  Widget build(BuildContext context) {
    // Check if this is an image occlusion card
    if (flashcard.isImageOcclusion) {
      return _buildImageOcclusionCard(context);
    }

    return Semantics(
        label: showAnswer
            ? 'Test question: ${flashcard.testContent}'
            : 'Learning material: ${flashcard.displayContent}',
        hint: showAnswer ? 'Select an answer option' : 'Tap to start the test',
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
                  // Front of card (LEARNING PHASE - Concept Notes)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(frontRotation * 3.14159),
                    child: _buildLearningPhase(
                      isVisible: isShowingFront,
                    ),
                  ),
                  // Back of card (TESTING PHASE - Question & Options)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(backRotation * 3.14159),
                    child: _buildTestingPhase(
                      isVisible: !isShowingFront,
                    ),
                  ),
                ],
              );
            },
          ),
        ));
  }

  /// Build FRONT of card - LEARNING PHASE with concept notes
  Widget _buildLearningPhase({required bool isVisible}) {
    return Container(
      width: double.infinity,
      height: 450, // Increased height for learning content
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.surfaceColor,
            AppTheme.surfaceColor.withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: isVisible
          ? Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phase Indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingM,
                      vertical: AppTheme.spacingS,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.school, size: 16, color: Colors.blue),
                        const SizedBox(width: AppTheme.spacingS),
                        Text(
                          '📚 LEARNING PHASE',
                          style: AppTheme.labelSmall.copyWith(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),

                  // Concept Title
                  if (flashcard.concept != null &&
                      flashcard.concept!.isNotEmpty) ...[
                    Text(
                      flashcard.concept!,
                      style: AppTheme.headline5.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Divider(color: AppTheme.borderColor.withValues(alpha: 0.3)),
                    const SizedBox(height: AppTheme.spacingS),
                  ],

                  // Diagram Display (if available)
                  if (flashcard.diagramData != null &&
                      flashcard.diagramData!.isNotEmpty) ...[
                    _buildDiagramDisplay(),
                    const SizedBox(height: AppTheme.spacingM),
                  ],

                  // Concept Notes (Study Material) - Now with LaTeX support!
                  Expanded(
                    child: SingleChildScrollView(
                      child: containsLatex(flashcard.displayContent)
                          ? MixedContentRenderer(
                              content: flashcard.displayContent,
                              textStyle: AppTheme.bodyLarge.copyWith(
                                height: 1.6,
                                color: AppTheme.textPrimary,
                              ),
                            )
                          : Text(
                              flashcard.displayContent,
                              style: AppTheme.bodyLarge.copyWith(
                                height: 1.6,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                    ),
                  ),

                  // Example (if available)
                  if (flashcard.example != null &&
                      flashcard.example!.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spacingM),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb,
                              color: Colors.amber, size: 20),
                          const SizedBox(width: AppTheme.spacingS),
                          Expanded(
                            child: Text(
                              flashcard.example!,
                              style: AppTheme.bodyMedium.copyWith(
                                fontStyle: FontStyle.italic,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: AppTheme.spacingM),

                  // Ready to test indicator
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingL,
                        vertical: AppTheme.spacingS,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app,
                              size: 16, color: AppTheme.primaryColor),
                          const SizedBox(width: AppTheme.spacingS),
                          Text(
                            'Ready? Tap to Test Your Knowledge →',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  /// Build BACK of card - TESTING PHASE with question and options
  Widget _buildTestingPhase({required bool isVisible}) {
    return Container(
      width: double.infinity,
      height: 450,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: isVisible
          ? Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phase Indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingM,
                      vertical: AppTheme.spacingS,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.quiz, size: 16, color: Colors.white),
                        const SizedBox(width: AppTheme.spacingS),
                        Text(
                          '🎯 TESTING PHASE',
                          style: AppTheme.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),

                  // Question Text - Now with LaTeX support!
                  containsLatex(flashcard.testContent)
                      ? MixedContentRenderer(
                          content: flashcard.testContent,
                          textStyle: AppTheme.headline6.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : Text(
                          flashcard.testContent,
                          style: AppTheme.headline6.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                  const SizedBox(height: AppTheme.spacingL),

                  // Multiple Choice Options
                  if (flashcard.options != null &&
                      flashcard.options!.isNotEmpty)
                    Expanded(
                      child: ListView.builder(
                        itemCount: flashcard.options!.length,
                        itemBuilder: (context, index) {
                          final option = flashcard.options![index];
                          final optionLetter =
                              String.fromCharCode(65 + index); // A, B, C, D

                          return Padding(
                            padding: const EdgeInsets.only(
                                bottom: AppTheme.spacingS),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => onOptionSelected?.call(index),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusM),
                                child: Container(
                                  padding:
                                      const EdgeInsets.all(AppTheme.spacingM),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius:
                                        BorderRadius.circular(AppTheme.radiusM),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            optionLetter,
                                            style: AppTheme.labelLarge.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppTheme.spacingM),
                                      Expanded(
                                        child: containsLatex(option)
                                            ? MixedContentRenderer(
                                                content: option,
                                                textStyle: AppTheme.bodyMedium
                                                    .copyWith(
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Text(
                                                option,
                                                style: AppTheme.bodyMedium
                                                    .copyWith(
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    // Fallback for legacy cards without options
                    Expanded(
                      child: Center(
                        child: Text(
                          flashcard.answer,
                          style: AppTheme.headline6.copyWith(
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                  // Difficulty Badge
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingM,
                        vertical: AppTheme.spacingS,
                      ),
                      decoration: BoxDecoration(
                        color: _getDifficultyColor(flashcard.difficulty)
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                      child: Text(
                        flashcard.difficulty.toUpperCase(),
                        style: AppTheme.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  /// Build diagram display widget for generated images
  /// Handles both base64 data and Firebase Storage URLs
  Widget _buildDiagramDisplay() {
    try {
      final data = flashcard.diagramData!;
      final mimeType = flashcard.diagramMimeType;

      // Check if this is a URL (from Firebase Storage) or base64 data
      final isUrl = mimeType == 'image/url' || data.startsWith('http');

      Widget imageWidget;
      if (isUrl) {
        // Load from Firebase Storage URL
        imageWidget = Image.network(
          data,
          fit: BoxFit.contain,
          semanticLabel: flashcard.diagramPrompt ?? 'Educational diagram',
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
            );
          },
        );
      } else {
        // Decode base64 data (legacy or cached diagrams)
        final imageBytes = base64Decode(data);
        imageWidget = Image.memory(
          imageBytes,
          fit: BoxFit.contain,
          semanticLabel: flashcard.diagramPrompt ?? 'Educational diagram',
        );
      }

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
          child: imageWidget,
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

  /// Build image occlusion card using ImageOcclusionWidget
  Widget _buildImageOcclusionCard(BuildContext context) {
    // Get image data
    String? base64Image;

    // Use diagram data for base64 image
    if (flashcard.diagramData != null) {
      base64Image = flashcard.diagramData;
    }

    // If no image available, show placeholder
    if (base64Image == null && flashcard.occlusionImageUrl == null) {
      return Container(
        width: double.infinity,
        height: 450,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: const Center(
          child: Text('No image available for occlusion'),
        ),
      );
    }

    // Convert occlusion regions from Map to OcclusionRegion objects
    final regions = <OcclusionRegion>[];
    if (flashcard.occlusionRegions != null) {
      for (final regionData in flashcard.occlusionRegions!) {
        regions.add(OcclusionRegion.fromMap(regionData));
      }
    }

    return Container(
      width: double.infinity,
      height: 450,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.surfaceColor,
            AppTheme.surfaceColor.withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXL - 2),
        child: ImageOcclusionWidget(
          base64Image: base64Image,
          imageUrl: flashcard.occlusionImageUrl,
          regions: regions,
          revealAll: showAnswer,
          onRegionTapped: (groupIndex) {
            SoundService().playCardFlip();
          },
        ),
      ),
    );
  }
}
