import 'package:flutter/material.dart';
import '../../models/flashcard_session.dart';
import '../../theme/app_theme.dart';
import '../../services/sound_service.dart';
import '../../services/tts_service.dart';
import 'flashcard_audio_controls.dart';

/// Enhanced Flashcard widget with flip animation and TTS support
class FlashcardWidgetWithAudio extends StatefulWidget {
  const FlashcardWidgetWithAudio({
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
      final text = widget.showAnswer
          ? widget.flashcard.answer
          : widget.flashcard.question;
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
    final currentText =
        widget.showAnswer ? widget.flashcard.answer : widget.flashcard.question;

    return Semantics(
      label: widget.showAnswer
          ? 'Flashcard answer: ${widget.flashcard.answer}'
          : 'Flashcard question: ${widget.flashcard.question}',
      hint: 'Tap to ${widget.showAnswer ? 'show question' : 'show answer'}',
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
                // Front of card (Question)
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(frontRotation * 3.14159),
                  child: _buildCardSide(
                    content: widget.flashcard.question,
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
                    content: widget.flashcard.answer,
                    isQuestion: false,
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

  Widget _buildCardSide({
    required String content,
    required bool isQuestion,
    required bool isVisible,
  }) {
    final textKey = GlobalKey();

    return Container(
      width: double.infinity,
      height: 300,
      decoration: BoxDecoration(
        color: isQuestion ? AppTheme.surfaceColor : AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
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
                          ? AppTheme.primaryColor.withOpacity(0.1)
                          : Colors.white.withOpacity(0.2),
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

                  const SizedBox(height: AppTheme.spacingL),

                  // Content with tap-to-read and highlighting
                  Expanded(
                    child: Center(
                      child: GestureDetector(
                        onTapDown: (details) =>
                            _handleTextTap(details, content, textKey),
                        child: _buildHighlightedText(
                          key: textKey,
                          text: content,
                          isQuestion: isQuestion,
                        ),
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
                      color: _getDifficultyColor(widget.flashcard.difficulty)
                          .withOpacity(
                        isQuestion ? 0.1 : 0.2,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: Text(
                      widget.flashcard.difficulty.toUpperCase(),
                      style: AppTheme.labelSmall.copyWith(
                        color: isQuestion
                            ? _getDifficultyColor(widget.flashcard.difficulty)
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (isQuestion) ...[
                    const SizedBox(height: AppTheme.spacingM),
                    Text(
                      'Tap to reveal answer • Tap text to read from there',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textTertiary,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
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
                  ? AppTheme.primaryColor.withOpacity(0.3)
                  : Colors.white.withOpacity(0.3),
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
