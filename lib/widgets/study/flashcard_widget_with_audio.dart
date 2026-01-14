import 'package:flutter/material.dart';
import '../../models/flashcard_session.dart';
import '../../theme/app_theme.dart';
import '../../services/sound_service.dart';
import '../../services/tts_service.dart';
import 'flashcard_audio_controls.dart';

/// Enhanced Flashcard widget with flip animation and TTS support
/// CONCEPT-TEST FORMAT (Learn-Then-Test):
/// - FRONT (LEARNING PHASE): Study material with TTS for accessibility
/// - BACK (TESTING PHASE): Question with multiple choice options
class FlashcardWidgetWithAudio extends StatefulWidget {
  const FlashcardWidgetWithAudio({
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
  State<FlashcardWidgetWithAudio> createState() =>
      _FlashcardWidgetWithAudioState();
}

class _FlashcardWidgetWithAudioState extends State<FlashcardWidgetWithAudio> {
  final TTSService _tts = TTSService();
  int _highlightStart = -1;
  int _highlightEnd = -1;

  @override
  void initState() {
    super.initState();
    _tts.initialize();

    // Listen to word progress for highlighting
    _tts.setWordProgressCallback((start, end, word) {
      if (mounted && _tts.highlightWords) {
        setState(() {
          _highlightStart = start;
          _highlightEnd = end;
        });
      }
    });

    // Clear highlight when speech completes
    _tts.setCompletionCallback(() {
      if (mounted) {
        setState(() {
          _highlightStart = -1;
          _highlightEnd = -1;
        });
      }
    });
  }

  @override
  void didUpdateWidget(FlashcardWidgetWithAudio oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Auto-play when card flips (if setting enabled)
    if (widget.showAnswer != oldWidget.showAnswer && _tts.autoPlayOnFlip) {
      // For concept-test: Read study material on front, question on back
      final text = widget.showAnswer
          ? widget.flashcard.testContent // TESTING PHASE: Read question
          : widget
              .flashcard.displayContent; // LEARNING PHASE: Read study material
      _tts.speak(text);
    }
  }

  Future<void> _handleCardTap() async {
    // Stop TTS when flipping card
    await _tts.stop();

    // Play flip sound
    if (widget.showAnswer) {
      await SoundService().playCardFlipBack();
    } else {
      await SoundService().playCardFlip();
    }

    widget.onTap();
  }

  Future<void> _handleTextTap(
      TapDownDetails details, String text, GlobalKey textKey) async {
    // Get tap position in text
    final RenderBox? renderBox =
        textKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final localPosition = renderBox.globalToLocal(details.globalPosition);

    // Calculate character position (simplified - for exact position, use TextPainter)
    final textSpan = TextSpan(
      text: text,
      style: widget.showAnswer
          ? AppTheme.headline6.copyWith(color: Colors.white)
          : AppTheme.headline6,
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    textPainter.layout(maxWidth: renderBox.size.width);

    final position = textPainter.getPositionForOffset(localPosition);
    final offset = position.offset;

    // Start reading from this position
    if (offset >= 0 && offset < text.length) {
      // Find the start of the word at this position
      int wordStart = offset;
      while (wordStart > 0 && text[wordStart - 1] != ' ') {
        wordStart--;
      }

      await _tts.speakFromPosition(text, wordStart);
    }
  }

  @override
  Widget build(BuildContext context) {
    // For concept-test: show study material on front, question on back
    final currentText = widget.showAnswer
        ? widget.flashcard.testContent
        : widget.flashcard.displayContent;

    return Semantics(
      label: widget.showAnswer
          ? 'Testing phase: ${widget.flashcard.testContent}'
          : 'Learning phase: ${widget.flashcard.displayContent}',
      hint: widget.showAnswer
          ? 'Select an answer option'
          : 'Tap to start the test',
      button: true,
      child: GestureDetector(
        onTap: _handleCardTap,
        child: AnimatedBuilder(
          animation: widget.flipAnimation,
          builder: (context, child) {
            final isShowingFront = widget.flipAnimation.value < 0.5;
            final frontRotation = widget.flipAnimation.value;
            final backRotation = widget.flipAnimation.value - 1.0;

            return Stack(
              children: [
                // Front of card (LEARNING PHASE - Study Material)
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

                // Audio Controls (overlay on current side)
                FlashcardAudioControls(
                  text: currentText,
                  isVisible: true,
                  buttonColor:
                      widget.showAnswer ? Colors.white : AppTheme.primaryColor,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Build FRONT of card - LEARNING PHASE with study material and TTS
  Widget _buildLearningPhase({required bool isVisible}) {
    final textKey = GlobalKey();

    return Container(
      width: double.infinity,
      height: 400,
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
                  if (widget.flashcard.concept != null &&
                      widget.flashcard.concept!.isNotEmpty) ...[
                    Text(
                      widget.flashcard.concept!,
                      style: AppTheme.headline5.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Divider(color: AppTheme.borderColor.withValues(alpha: 0.3)),
                    const SizedBox(height: AppTheme.spacingS),
                  ],

                  // Study Material with tap-to-read
                  Expanded(
                    child: SingleChildScrollView(
                      child: GestureDetector(
                        onTapDown: (details) => _handleTextTap(
                            details, widget.flashcard.displayContent, textKey),
                        child: _buildHighlightedText(
                          key: textKey,
                          text: widget.flashcard.displayContent,
                          isQuestion: true,
                        ),
                      ),
                    ),
                  ),

                  // Example (if available)
                  if (widget.flashcard.example != null &&
                      widget.flashcard.example!.isNotEmpty) ...[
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
                              widget.flashcard.example!,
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
                            'Ready? Tap to Test →',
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
    final textKey = GlobalKey();

    return Container(
      width: double.infinity,
      height: 400,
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

                  // Question Text with TTS
                  GestureDetector(
                    onTapDown: (details) => _handleTextTap(
                        details, widget.flashcard.testContent, textKey),
                    child: _buildHighlightedText(
                      key: textKey,
                      text: widget.flashcard.testContent,
                      isQuestion: false,
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingL),

                  // Multiple Choice Options
                  if (widget.flashcard.options != null &&
                      widget.flashcard.options!.isNotEmpty)
                    Expanded(
                      child: ListView.builder(
                        itemCount: widget.flashcard.options!.length,
                        itemBuilder: (context, index) {
                          final option = widget.flashcard.options![index];
                          final optionLetter = String.fromCharCode(65 + index);

                          return Padding(
                            padding: const EdgeInsets.only(
                                bottom: AppTheme.spacingS),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () =>
                                    widget.onOptionSelected?.call(index),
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
                                      color: Colors.white.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.2),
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
                                        child: Text(
                                          option,
                                          style: AppTheme.bodyMedium.copyWith(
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
                    // Fallback for legacy cards
                    Expanded(
                      child: Center(
                        child: Text(
                          widget.flashcard.answer,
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
                        color: _getDifficultyColor(widget.flashcard.difficulty)
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                      child: Text(
                        widget.flashcard.difficulty.toUpperCase(),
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

  Widget _buildHighlightedText({
    required Key key,
    required String text,
    required bool isQuestion,
  }) {
    // If no highlighting or not playing, show normal text
    if (!_tts.highlightWords || !_tts.isPlaying || _highlightStart < 0) {
      return Text(
        key: key,
        text,
        style: isQuestion
            ? AppTheme.headline6
            : AppTheme.headline6.copyWith(color: Colors.white),
        textAlign: TextAlign.center,
      );
    }

    // Build text with highlighted word
    final beforeHighlight = text.substring(0, _highlightStart);
    final highlighted = text.substring(_highlightStart, _highlightEnd);
    final afterHighlight = text.substring(_highlightEnd);

    return RichText(
      key: key,
      textAlign: TextAlign.center,
      text: TextSpan(
        style: isQuestion
            ? AppTheme.headline6
            : AppTheme.headline6.copyWith(color: Colors.white),
        children: [
          TextSpan(text: beforeHighlight),
          TextSpan(
            text: highlighted,
            style: TextStyle(
              backgroundColor: isQuestion
                  ? AppTheme.primaryColor.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.3),
              fontWeight: FontWeight.bold,
              color: isQuestion ? AppTheme.primaryColor : Colors.white,
            ),
          ),
          TextSpan(text: afterHighlight),
        ],
      ),
    );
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

  @override
  void dispose() {
    _tts.stop();
    _tts.clearCallbacks();
    super.dispose();
  }
}
