import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/enhanced_battle.dart';

/// Essay question flashcard widget for battle mode
/// Displays essay questions with text input and character limits
class EssayFlashcard extends StatefulWidget {
  const EssayFlashcard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.totalQuestions,
    required this.timeRemaining,
    required this.onAnswerSubmitted,
    this.isAnswered = false,
    this.submittedAnswer,
    this.score,
    this.feedback,
    this.showResults = false,
    this.isGrading = false,
  });

  final BattleQuestion question;
  final int questionNumber;
  final int totalQuestions;
  final Duration timeRemaining;
  final Function(String) onAnswerSubmitted;
  final bool isAnswered;
  final String? submittedAnswer;
  final double? score; // 0.0 to 1.0
  final String? feedback;
  final bool showResults;
  final bool isGrading;

  @override
  State<EssayFlashcard> createState() => _EssayFlashcardState();
}

class _EssayFlashcardState extends State<EssayFlashcard>
    with TickerProviderStateMixin {
  late AnimationController _shimmerController;
  late AnimationController _pulseController;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _pulseAnimation;

  late TextEditingController _textController;
  late FocusNode _focusNode;

  static const int maxCharacters = 1000;
  static const int minCharacters = 50;

  @override
  void initState() {
    super.initState();

    _textController = TextEditingController(text: widget.submittedAnswer ?? '');
    _focusNode = FocusNode();

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _shimmerAnimation = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.03,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _shimmerController.repeat();
    if (!widget.isAnswered) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    _shimmerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(EssayFlashcard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnswered && !oldWidget.isAnswered) {
      _pulseController.stop();
    }
  }

  Color get _timeColor {
    final seconds = widget.timeRemaining.inSeconds;
    if (seconds <= 10) return Colors.red;
    if (seconds <= 30) return Colors.orange;
    return Colors.green;
  }

  int get _characterCount => _textController.text.length;
  bool get _canSubmit => _characterCount >= minCharacters && !widget.isAnswered;

  void _handleSubmit() {
    if (!_canSubmit) return;

    HapticFeedback.mediumImpact();
    widget.onAnswerSubmitted(_textController.text.trim());
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.isAnswered ? 1.0 : _pulseAnimation.value,
          child: child,
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.showResults
                ? _getResultGradient()
                : [
                    Colors.deepPurple.shade400.withValues(alpha: 0.9),
                    Colors.purple.shade600.withValues(alpha: 0.9),
                  ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Shimmer effect
            AnimatedBuilder(
              animation: _shimmerAnimation,
              builder: (context, child) {
                return Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: OverflowBox(
                      maxWidth: double.infinity,
                      child: Transform.translate(
                        offset: Offset(_shimmerAnimation.value * 500, 0),
                        child: Container(
                          width: 200,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white.withValues(alpha: 0.1),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Main content
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with question number and timer
                  _buildHeader(),
                  const SizedBox(height: 20),

                  // Question text
                  _buildQuestionText(),
                  const SizedBox(height: 24),

                  // Text input area or submitted answer
                  if (!widget.showResults)
                    _buildTextInput()
                  else
                    _buildSubmittedAnswer(),

                  const SizedBox(height: 16),

                  // Character counter
                  if (!widget.showResults) _buildCharacterCounter(),

                  // Results section
                  if (widget.showResults) _buildResults(),

                  const SizedBox(height: 20),

                  // Submit button or grading indicator
                  if (widget.isGrading)
                    _buildGradingIndicator()
                  else if (!widget.isAnswered)
                    _buildSubmitButton()
                  else if (widget.showResults)
                    _buildResultsSummary(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Question number
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Text(
            'Question ${widget.questionNumber}/${widget.totalQuestions}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // Timer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _timeColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _timeColor.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.timer_outlined,
                color: _timeColor,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                '${widget.timeRemaining.inMinutes}:${(widget.timeRemaining.inSeconds % 60).toString().padLeft(2, '0')}',
                style: TextStyle(
                  color: _timeColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionText() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              widget.question.question,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _focusNode.hasFocus
              ? Colors.deepPurple
              : Colors.white.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          if (_focusNode.hasFocus)
            BoxShadow(
              color: Colors.deepPurple.withValues(alpha: 0.3),
              blurRadius: 12,
              spreadRadius: 2,
            ),
        ],
      ),
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        maxLength: maxCharacters,
        maxLines: 10,
        minLines: 6,
        enabled: !widget.isAnswered,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 16,
          height: 1.5,
        ),
        decoration: InputDecoration(
          hintText:
              'Type your answer here... (minimum $minCharacters characters)',
          hintStyle: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 15,
          ),
          contentPadding: const EdgeInsets.all(20),
          border: InputBorder.none,
          counterText: '', // Hide default counter
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildSubmittedAnswer() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green.shade600,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Your Answer',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.submittedAnswer ?? '',
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterCounter() {
    final isValid = _characterCount >= minCharacters;
    final progress = (_characterCount / minCharacters).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isValid ? Colors.green : Colors.orange,
                  ),
                  minHeight: 6,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$_characterCount / $maxCharacters',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        if (!isValid) ...[
          const SizedBox(height: 8),
          Text(
            'Minimum ${minCharacters - _characterCount} more characters required',
            style: TextStyle(
              color: Colors.orange.shade200,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _canSubmit ? _handleSubmit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.deepPurple,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.5),
          elevation: _canSubmit ? 8 : 0,
          shadowColor: Colors.black.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _canSubmit ? Icons.send_rounded : Icons.lock_outline,
              size: 22,
            ),
            const SizedBox(width: 12),
            Text(
              _canSubmit ? 'Submit Answer' : 'Write more to submit',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradingIndicator() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI is grading your answer...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'This may take a few moments',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (widget.score == null) return const SizedBox.shrink();

    final percentage = (widget.score! * 100).round();
    final scoreColor = _getScoreColor(widget.score!);

    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scoreColor.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Score header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getScoreIcon(widget.score!),
                  color: scoreColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Score',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        color: scoreColor,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Feedback
          if (widget.feedback != null && widget.feedback!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 16),
            const Text(
              'AI Feedback',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.feedback!,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultsSummary() {
    if (widget.score == null) return const SizedBox.shrink();

    final earnedPoints = (widget.question.points * widget.score!).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Points Earned',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            children: [
              Text(
                '$earnedPoints',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                ' / ${widget.question.points}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Color> _getResultGradient() {
    if (widget.score == null) {
      return [
        Colors.deepPurple.shade400.withValues(alpha: 0.9),
        Colors.purple.shade600.withValues(alpha: 0.9),
      ];
    }

    final score = widget.score!;
    if (score >= 0.9) {
      return [
        Colors.green.shade400.withValues(alpha: 0.9),
        Colors.green.shade600.withValues(alpha: 0.9),
      ];
    } else if (score >= 0.7) {
      return [
        Colors.blue.shade400.withValues(alpha: 0.9),
        Colors.blue.shade600.withValues(alpha: 0.9),
      ];
    } else if (score >= 0.5) {
      return [
        Colors.orange.shade400.withValues(alpha: 0.9),
        Colors.orange.shade600.withValues(alpha: 0.9),
      ];
    } else {
      return [
        Colors.red.shade400.withValues(alpha: 0.9),
        Colors.red.shade600.withValues(alpha: 0.9),
      ];
    }
  }

  Color _getScoreColor(double score) {
    if (score >= 0.9) return Colors.green.shade400;
    if (score >= 0.7) return Colors.blue.shade400;
    if (score >= 0.5) return Colors.orange.shade400;
    return Colors.red.shade400;
  }

  IconData _getScoreIcon(double score) {
    if (score >= 0.9) return Icons.emoji_events;
    if (score >= 0.7) return Icons.thumb_up;
    if (score >= 0.5) return Icons.trending_up;
    return Icons.trending_down;
  }
}
