import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UniversalQuestionFlashcard extends StatefulWidget {
  const UniversalQuestionFlashcard({
    super.key,
    required this.question,
    required this.options,
    this.correctAnswer,
    this.explanation,
    this.hint,
    this.difficulty = 'medium',
    required this.questionNumber,
    required this.totalQuestions,
    this.timeRemaining,
    required this.onAnswerSelected,
    this.isAnswered = false,
    this.selectedAnswer,
    this.showCorrectAnswer = false,
    this.onFlip,
    this.isFlipped = false,
    this.mode = 'study',
    this.allowFlip = true,
  });
  final String question;
  final List<String> options;
  final String? correctAnswer;
  final String? explanation;
  final String? hint;
  final String difficulty;
  final int questionNumber;
  final int totalQuestions;
  final Duration? timeRemaining;
  final Function(String) onAnswerSelected;
  final bool isAnswered;
  final String? selectedAnswer;
  final bool showCorrectAnswer;
  final VoidCallback? onFlip;
  final bool isFlipped;
  final String mode; // 'battle', 'exam', 'study', 'practice'
  final bool allowFlip;

  @override
  State<UniversalQuestionFlashcard> createState() =>
      _UniversalQuestionFlashcardState();
}

class _UniversalQuestionFlashcardState extends State<UniversalQuestionFlashcard>
    with TickerProviderStateMixin {
  late AnimationController _flipController;
  late AnimationController _pulseController;
  late AnimationController _shimmerController;
  late Animation<double> _flipAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();

    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _flipAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _shimmerAnimation = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    ));

    if (widget.isFlipped) {
      _flipController.value = 1.0;
    }

    _pulseController.repeat(reverse: true);
    _shimmerController.repeat();
  }

  @override
  void dispose() {
    _flipController.dispose();
    _pulseController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16.0),
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: _buildFlashcard(),
          );
        },
      ),
    );
  }

  Widget _buildFlashcard() {
    return GestureDetector(
      onTap: widget.allowFlip ? widget.onFlip : null,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final isShowingFront = _flipAnimation.value < 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(_flipAnimation.value * 3.14159),
            child: isShowingFront ? _buildFront() : _buildBack(),
          );
        },
      ),
    );
  }

  Widget _buildFront() {
    return Container(
      height: 500,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: _getModeGradient(),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            _buildShimmerEffect(),
            _buildQuestionContent(),
            _buildProgressIndicator(),
            if (widget.timeRemaining != null) _buildTimer(),
            _buildModeIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _buildBack() {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()..rotateY(3.14159),
      child: Container(
        height: 500,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: _getModeGradient(isBack: true),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: _buildAnswerContent(),
        ),
      ),
    );
  }

  LinearGradient _getModeGradient({bool isBack = false}) {
    switch (widget.mode) {
      case 'battle':
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isBack
              ? [
                  const Color(0xFFf093fb),
                  const Color(0xFFf5576c),
                ]
              : [
                  const Color(0xFF667eea),
                  const Color(0xFF764ba2),
                ],
        );
      case 'exam':
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isBack
              ? [
                  const Color(0xFFff9a9e),
                  const Color(0xFFfecfef),
                ]
              : [
                  const Color(0xFFa8edea),
                  const Color(0xFFfed6e3),
                ],
        );
      case 'practice':
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isBack
              ? [
                  const Color(0xFFfa709a),
                  const Color(0xFFfee140),
                ]
              : [
                  const Color(0xFF4facfe),
                  const Color(0xFF00f2fe),
                ],
        );
      case 'study':
      default:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isBack
              ? [
                  const Color(0xFFffecd2),
                  const Color(0xFFfcb69f),
                ]
              : [
                  const Color(0xFFa8caba),
                  const Color(0xFF5d4e75),
                ],
        );
    }
  }

  Widget _buildShimmerEffect() {
    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        return Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(_shimmerAnimation.value - 1, 0),
                end: Alignment(_shimmerAnimation.value, 0),
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.1),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuestionContent() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildQuestionHeader(),
          const SizedBox(height: 20),
          Expanded(
            child: _buildQuestionText(),
          ),
          const SizedBox(height: 20),
          _buildAnswerOptions(),
          const SizedBox(height: 20),
          if (widget.hint != null && widget.hint!.isNotEmpty)
            _buildHintButton(),
        ],
      ),
    );
  }

  Widget _buildQuestionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Question ${widget.questionNumber}/${widget.totalQuestions}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            widget.difficulty.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionText() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        widget.question,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildAnswerOptions() {
    return Column(
      children: widget.options.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        final isSelected = widget.selectedAnswer == option;
        final isCorrect =
            widget.showCorrectAnswer && option == widget.correctAnswer;
        final isWrong = widget.showCorrectAnswer &&
            isSelected &&
            option != widget.correctAnswer;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isAnswered
                  ? null
                  : () => widget.onAnswerSelected(option),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _getOptionColor(isSelected, isCorrect, isWrong),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        _getOptionBorderColor(isSelected, isCorrect, isWrong),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color:
                            _getOptionIconColor(isSelected, isCorrect, isWrong),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + index), // A, B, C, D
                          style: TextStyle(
                            color: _getOptionTextColor(
                                isSelected, isCorrect, isWrong),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          color: _getOptionTextColor(
                              isSelected, isCorrect, isWrong),
                          fontSize: 16,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (isCorrect)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 24,
                      )
                    else if (isWrong)
                      const Icon(
                        Icons.cancel,
                        color: Colors.red,
                        size: 24,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _getOptionColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (isCorrect) return Colors.green.withValues(alpha: 0.2);
    if (isWrong) return Colors.red.withValues(alpha: 0.2);
    if (isSelected) return Colors.white.withValues(alpha: 0.3);
    return Colors.white.withValues(alpha: 0.1);
  }

  Color _getOptionBorderColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (isCorrect) return Colors.green;
    if (isWrong) return Colors.red;
    if (isSelected) return Colors.white;
    return Colors.white.withValues(alpha: 0.3);
  }

  Color _getOptionIconColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (isCorrect) return Colors.green;
    if (isWrong) return Colors.red;
    if (isSelected) return Colors.white;
    return Colors.white.withValues(alpha: 0.7);
  }

  Color _getOptionTextColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (isCorrect || isWrong) return Colors.white;
    if (isSelected) return Colors.white;
    return Colors.white.withValues(alpha: 0.9);
  }

  Widget _buildHintButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          HapticFeedback.lightImpact();
          _showHintDialog();
        },
        icon: const Icon(Icons.lightbulb_outline),
        label: const Text('Show Hint'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amber.withValues(alpha: 0.2),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerContent() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Explanation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                widget.explanation ?? 'No explanation available.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (widget.correctAnswer != null) _buildCorrectAnswerHighlight(),
        ],
      ),
    );
  }

  Widget _buildCorrectAnswerHighlight() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.green,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Correct Answer: ${widget.correctAnswer}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.3),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widget.questionNumber / widget.totalQuestions,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimer() {
    final minutes = widget.timeRemaining!.inMinutes;
    final seconds = widget.timeRemaining!.inSeconds % 60;
    final timeString =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return Positioned(
      top: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer,
              color: _getTimerColor(),
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              timeString,
              style: TextStyle(
                color: _getTimerColor(),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeIndicator() {
    return Positioned(
      top: 16,
      left: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _getModeColor().withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getModeIcon(),
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              widget.mode.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getModeColor() {
    switch (widget.mode) {
      case 'battle':
        return Colors.red;
      case 'exam':
        return Colors.orange;
      case 'practice':
        return Colors.blue;
      case 'study':
      default:
        return Colors.green;
    }
  }

  IconData _getModeIcon() {
    switch (widget.mode) {
      case 'battle':
        return Icons.sports_esports;
      case 'exam':
        return Icons.quiz;
      case 'practice':
        return Icons.school;
      case 'study':
      default:
        return Icons.book;
    }
  }

  Color _getTimerColor() {
    if (widget.timeRemaining == null) return Colors.white;
    final totalSeconds = widget.timeRemaining!.inSeconds;
    if (totalSeconds <= 30) return Colors.red;
    if (totalSeconds <= 60) return Colors.orange;
    return Colors.white;
  }

  void _showHintDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.lightbulb, color: Colors.amber),
            SizedBox(width: 8),
            Text('Hint'),
          ],
        ),
        content: Text(
          widget.hint!,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}
