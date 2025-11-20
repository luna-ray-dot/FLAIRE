import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/vs2015.dart'; // VS Code dark theme
import '../study/lesson_progress_widgets.dart';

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
    this.questionType = 'multiple_choice',
    // Essay question fields
    this.minWords,
    this.maxWords,
    this.rubric,
    // Code question fields
    this.programmingLanguage,
    this.starterCode,
    // Math question fields
    this.latexFormula,
    this.requiresWorkShown,
    // Matching question fields
    this.matchingPairs,
    this.matchingOptions,
    // Recycling metadata
    this.timesReused,
    this.isVariation,
    this.variationNumber,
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
  final String
      questionType; // 'multiple_choice', 'true_false', 'essay', 'code', 'math', 'matching', 'fill_blank'

  // Essay question fields
  final int? minWords;
  final int? maxWords;
  final String? rubric;

  // Code question fields
  final String? programmingLanguage;
  final String? starterCode;

  // Math question fields
  final String? latexFormula;
  final bool? requiresWorkShown;

  // Matching question fields
  final Map<String, String>? matchingPairs;
  final List<String>? matchingOptions;

  // Recycling metadata
  final int? timesReused;
  final bool? isVariation;
  final int? variationNumber;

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

  // Controllers for new question types
  final TextEditingController _essayController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _mathAnswerController = TextEditingController();
  final TextEditingController _mathWorkController = TextEditingController();
  final TextEditingController _fillBlankController = TextEditingController();

  // State for word count
  int _wordCount = 0;

  // State for matching questions
  final Map<String, String> _matchingAnswers = {};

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
    _essayController.dispose();
    _codeController.dispose();
    _mathAnswerController.dispose();
    _mathWorkController.dispose();
    _fillBlankController.dispose();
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
            // Recycling badge (if applicable)
            if (widget.timesReused != null && widget.timesReused! > 0 ||
                widget.isVariation == true)
              FlashcardRecyclingBadge(
                flashcard: {
                  'timesReused': widget.timesReused ?? 0,
                  'isVariation': widget.isVariation ?? false,
                  'variationNumber': widget.variationNumber ?? 1,
                },
              ),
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
    // Route to appropriate answer widget based on question type
    switch (widget.questionType) {
      case 'essay':
        return _buildEssayInput();
      case 'code':
        return _buildCodeInput();
      case 'math':
        return _buildMathInput();
      case 'matching':
        return _buildMatchingInput();
      case 'fill_blank':
      case 'fill_in_blank':
        return _buildFillBlankInput();
      case 'true_false':
        return _buildTrueFalseOptions();
      case 'multiple_choice':
      default:
        return _buildMultipleChoiceOptions();
    }
  }

  Widget _buildMultipleChoiceOptions() {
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

  // ========== NEW QUESTION TYPE WIDGETS ==========

  /// Essay question input with word counter
  Widget _buildEssayInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Essay (${widget.minWords ?? 0}-${widget.maxWords ?? 500} words):',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                constraints:
                    const BoxConstraints(minHeight: 150, maxHeight: 200),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _essayController,
                  maxLines: null,
                  enabled: !widget.isAnswered,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 15,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type your essay here...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                  ),
                  onChanged: (text) {
                    setState(() {
                      _wordCount = text
                          .trim()
                          .split(RegExp(r'\s+'))
                          .where((w) => w.isNotEmpty)
                          .length;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Words: $_wordCount',
                    style: TextStyle(
                      color: _wordCount < (widget.minWords ?? 0)
                          ? Colors.red.shade300
                          : _wordCount > (widget.maxWords ?? 500)
                              ? Colors.orange.shade300
                              : Colors.green.shade300,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  if (!widget.isAnswered)
                    ElevatedButton.icon(
                      onPressed: _wordCount >= (widget.minWords ?? 0) &&
                              _wordCount <= (widget.maxWords ?? 500)
                          ? () => widget.onAnswerSelected(_essayController.text)
                          : null,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Submit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Code question input with syntax highlighting placeholder
  Widget _buildCodeInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.code,
              color: Colors.white.withValues(alpha: 0.8),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Language: ${widget.programmingLanguage ?? "Python"}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Display starter code with syntax highlighting if provided
        if (widget.starterCode != null && widget.starterCode!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E), // VS Code dark theme color
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.blue.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Colors.amber.shade300,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Starter Code:',
                      style: TextStyle(
                        color: Colors.amber.shade300,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Syntax highlighted starter code
                HighlightView(
                  widget.starterCode!,
                  language: _getHighlightLanguage(widget.programmingLanguage),
                  theme: vs2015Theme,
                  padding: const EdgeInsets.all(8),
                  textStyle: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Student code editor
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E), // VS Code dark theme color
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.starterCode != null
                    ? 'Your Solution:'
                    : 'Write Your Code:',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              // Line numbers and code editor
              Container(
                constraints:
                    const BoxConstraints(minHeight: 150, maxHeight: 250),
                child: TextField(
                  controller: _codeController,
                  maxLines: null,
                  enabled: !widget.isAnswered,
                  style: const TextStyle(
                    color: Color(0xFFD4D4D4), // VS Code text color
                    fontSize: 14,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    hintText: '// Write your code here...\n\n\n',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
              const Divider(color: Colors.white24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '💡 Tip: Test your code before submitting',
                    style: TextStyle(
                      color: Colors.amber.shade300,
                      fontSize: 12,
                    ),
                  ),
                  if (!widget.isAnswered)
                    ElevatedButton.icon(
                      onPressed: () =>
                          widget.onAnswerSelected(_codeController.text),
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('Submit Code'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Math question input with LaTeX display placeholder
  Widget _buildMathInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.latexFormula != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            child: _buildLatexFormula(widget.latexFormula!),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Answer:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _mathAnswerController,
                enabled: !widget.isAnswered,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Enter your answer (e.g., x = 5, y = 3)',
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              if (widget.requiresWorkShown == true) ...[
                const SizedBox(height: 16),
                const Text(
                  'Show Your Work (Optional but Recommended):',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _mathWorkController,
                  maxLines: 4,
                  enabled: !widget.isAnswered,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Explain your steps...',
                    hintStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (!widget.isAnswered)
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final answer = _mathAnswerController.text;
                      final work = _mathWorkController.text;
                      widget.onAnswerSelected(
                          work.isNotEmpty ? '$answer|||$work' : answer);
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Submit Answer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Helper method to build LaTeX formula with error handling
  Widget _buildLatexFormula(String latex) {
    try {
      return Math.tex(
        latex,
        textStyle: const TextStyle(
          color: Colors.white,
          fontSize: 20,
        ),
        mathStyle: MathStyle.display,
      );
    } catch (e) {
      // Fallback to monospace display if LaTeX parsing fails
      return Column(
        children: [
          Text(
            latex,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: 'monospace',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '⚠️ Invalid LaTeX syntax - showing raw formula',
            style: TextStyle(
              color: Colors.orange.withValues(alpha: 0.8),
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }
  }

  /// Helper method to map programming language to highlight.js language name
  String _getHighlightLanguage(String? programmingLanguage) {
    if (programmingLanguage == null) return 'python';

    final language = programmingLanguage.toLowerCase();

    // Map common language names to highlight.js names
    final languageMap = {
      'python': 'python',
      'java': 'java',
      'javascript': 'javascript',
      'js': 'javascript',
      'typescript': 'typescript',
      'ts': 'typescript',
      'c': 'c',
      'c++': 'cpp',
      'cpp': 'cpp',
      'c#': 'csharp',
      'csharp': 'csharp',
      'ruby': 'ruby',
      'go': 'go',
      'rust': 'rust',
      'swift': 'swift',
      'kotlin': 'kotlin',
      'php': 'php',
      'html': 'xml',
      'css': 'css',
      'sql': 'sql',
      'dart': 'dart',
    };

    return languageMap[language] ?? 'python';
  }

  /// Matching question with drag-drop placeholder
  Widget _buildMatchingInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Drag to match each term with its definition:',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            children: [
              // Simple matching UI (drag-drop will be enhanced with reorderable package)
              ...widget.options.asMap().entries.map((entry) {
                final term = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue),
                          ),
                          child: Text(
                            term,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward, color: Colors.white70),
                      ),
                      Expanded(
                        flex: 2,
                        child: DropdownButton<String>(
                          value: _matchingAnswers[term],
                          hint: const Text('Select match'),
                          isExpanded: true,
                          dropdownColor: Colors.grey.shade800,
                          items: widget.matchingOptions?.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(
                                option,
                                style: const TextStyle(color: Colors.white),
                              ),
                            );
                          }).toList(),
                          onChanged: widget.isAnswered
                              ? null
                              : (value) {
                                  setState(() {
                                    if (value != null) {
                                      _matchingAnswers[term] = value;
                                    }
                                  });
                                },
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              if (!widget.isAnswered)
                ElevatedButton.icon(
                  onPressed: _matchingAnswers.length == widget.options.length
                      ? () => widget.onAnswerSelected(
                            _matchingAnswers.entries
                                .map((e) => '${e.key}:${e.value}')
                                .join('|'),
                          )
                      : null,
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(
                      'Submit Matches (${_matchingAnswers.length}/${widget.options.length})'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Fill in the blank input
  Widget _buildFillBlankInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fill in the blank:',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fillBlankController,
            enabled: !widget.isAnswered,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Type your answer here...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
            onSubmitted: (value) => widget.onAnswerSelected(value),
          ),
          const SizedBox(height: 12),
          if (!widget.isAnswered)
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () =>
                    widget.onAnswerSelected(_fillBlankController.text),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Submit'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// True/False options
  Widget _buildTrueFalseOptions() {
    return Column(
      children: [
        // True option
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isAnswered
                  ? null
                  : () => widget.onAnswerSelected('true'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.selectedAnswer == 'true'
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.selectedAnswer == 'true'
                        ? Colors.green
                        : Colors.white.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: widget.selectedAnswer == 'true'
                          ? Colors.green
                          : Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'TRUE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // False option
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isAnswered
                  ? null
                  : () => widget.onAnswerSelected('false'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.selectedAnswer == 'false'
                      ? Colors.red.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.selectedAnswer == 'false'
                        ? Colors.red
                        : Colors.white.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cancel,
                      color: widget.selectedAnswer == 'false'
                          ? Colors.red
                          : Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'FALSE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
