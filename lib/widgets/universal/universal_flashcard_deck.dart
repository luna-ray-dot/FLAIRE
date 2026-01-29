import 'dart:async';
import 'package:flutter/material.dart';
import 'universal_question_flashcard.dart';
import '../../services/sound_service.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../core/events/app_event_bus.dart';

/// Controller to imperatively control a UniversalFlashcardDeck instance.
class UniversalFlashcardDeckController {
  bool Function(int oneBased)? _jumpToIndexImpl;
  bool Function(String id)? _jumpToIdImpl;

  bool get isAttached => _jumpToIndexImpl != null;

  /// Jump to a specific 1-based question index.
  bool jumpToIndex(int oneBasedIndex) {
    return _jumpToIndexImpl?.call(oneBasedIndex) ?? false;
  }

  /// Jump to a question by its source identifier (expects 'id' in questions).
  bool jumpToId(String id) {
    return _jumpToIdImpl?.call(id) ?? false;
  }

  void _attach({
    required bool Function(int oneBased) jumpIndex,
    required bool Function(String id) jumpId,
  }) {
    _jumpToIndexImpl = jumpIndex;
    _jumpToIdImpl = jumpId;
  }

  void _detach() {
    _jumpToIndexImpl = null;
    _jumpToIdImpl = null;
  }
}

class UniversalFlashcardDeck extends StatefulWidget {
  const UniversalFlashcardDeck({
    super.key,
    required this.questions,
    this.timePerQuestion,
    required this.onAnswerSubmitted,
    required this.onDeckCompleted,
    this.showExplanations = true,
    this.allowFlip = true,
    this.mode = 'study',
    this.autoAdvance = true,
    this.onQuestionChanged,
    this.sessionId,
    this.subject,
    this.topic,
    this.examId,
    this.controller,
  });
  final List<Map<String, dynamic>> questions;
  final Duration? timePerQuestion;
  final Function(String, int) onAnswerSubmitted;
  final Function() onDeckCompleted;
  final bool showExplanations;
  final bool allowFlip;
  final String mode; // 'battle', 'exam', 'study', 'practice'
  final bool autoAdvance;
  final ValueChanged<int>? onQuestionChanged; // 1-based index
  // Optional analytics context
  final String? sessionId;
  final String? subject;
  final String? topic;
  final String? examId;
  final UniversalFlashcardDeckController? controller;

  @override
  State<UniversalFlashcardDeck> createState() => _UniversalFlashcardDeckState();
}

class _UniversalFlashcardDeckState extends State<UniversalFlashcardDeck>
    with TickerProviderStateMixin {
  int _currentQuestionIndex = 0;
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  final Map<int, String> _userAnswers = {};
  final Map<int, bool> _questionFlipped = {};
  final Map<int, bool> _questionAnswered = {};

  Duration? _timeRemaining;
  DateTime? _questionStartTime;
  Timer? _timer;
  late DateTime _deckStartTime;
  final AnalyticsService _analytics = AnalyticsService();

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    if (widget.timePerQuestion != null) {
      _timeRemaining = widget.timePerQuestion;
      _questionStartTime = DateTime.now();
      _startTimer();
    }

    _slideController.forward();
    _fadeController.forward();

    // Notify initial question
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onQuestionChanged?.call(_currentQuestionIndex + 1);
    });

    // Track deck start
    _deckStartTime = DateTime.now();
    // ignore: unawaited_futures
    _analytics
        .logEvent(eventName: AnalyticsEvents.flashcardDeckStarted, parameters: {
      'mode': widget.mode,
      'total_questions': widget.questions.length,
      if (widget.sessionId != null) 'session_id': widget.sessionId,
      if (widget.examId != null) 'exam_id': widget.examId,
      if (widget.subject != null) 'subject': widget.subject,
      if (widget.topic != null) 'topic': widget.topic,
    });

    // Attach controller if provided
    widget.controller?._attach(
      jumpIndex: _jumpToIndex,
      jumpId: _jumpToId,
    );
  }

  @override
  void dispose() {
    // Detach controller
    widget.controller?._detach();
    _timer?.cancel();
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant UniversalFlashcardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(
        jumpIndex: _jumpToIndex,
        jumpId: _jumpToId,
      );
    }
  }

  void _startTimer() {
    if (widget.timePerQuestion == null) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          final elapsed = DateTime.now().difference(_questionStartTime!);
          _timeRemaining = widget.timePerQuestion! - elapsed;

          if (_timeRemaining!.isNegative) {
            _timeRemaining = Duration.zero;
            _handleTimeUp();
          }
        });
      }
    });
  }

  void _handleTimeUp() {
    if (!_questionAnswered[_currentQuestionIndex]!) {
      _submitAnswer('', _currentQuestionIndex);
    }
  }

  void _submitAnswer(String answer, int questionIndex) async {
    if (_questionAnswered[questionIndex]!) return;

    setState(() {
      _userAnswers[questionIndex] = answer;
      _questionAnswered[questionIndex] = true;
    });

    // Play appropriate sound and haptic feedback based on answer correctness
    final currentQuestion = widget.questions[questionIndex];
    final correctAnswer = currentQuestion['correctAnswer'] ?? '';
    final isCorrect = answer == correctAnswer;

    if (isCorrect) {
      await SoundService().playCorrectAnswer();
    } else {
      await SoundService().playIncorrectAnswer();
    }

    // Emit FlashcardReviewedEvent for cross-feature communication
    final flashcardId = currentQuestion['id']?.toString() ??
        'card_${questionIndex}_${DateTime.now().millisecondsSinceEpoch}';
    final responseTime =
        widget.timePerQuestion != null && _timeRemaining != null
            ? widget.timePerQuestion! - _timeRemaining!
            : null;

    AppEventBus.instance.emit(FlashcardReviewedEvent(
      userId: '', // Will be populated by event listener from auth context
      flashcardId: flashcardId,
      rating: isCorrect ? 'correct' : 'incorrect',
      wasCorrect: isCorrect,
      subject: widget.subject ?? 'unknown',
      topic: widget.topic ?? 'unknown',
      responseTime: responseTime,
    ));

    widget.onAnswerSubmitted(answer, questionIndex);

    // Auto-advance after a short delay
    if (widget.autoAdvance) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          _nextQuestion();
        }
      });
    }
  }

  void _nextQuestion() async {
    if (_currentQuestionIndex < widget.questions.length - 1) {
      _goToIndex(_currentQuestionIndex + 1);
    } else {
      await SoundService().playSessionComplete();
      final duration = DateTime.now().difference(_deckStartTime);
      // ignore: unawaited_futures
      _analytics.logEvent(
          eventName: AnalyticsEvents.flashcardDeckCompleted,
          parameters: {
            'mode': widget.mode,
            'total_questions': widget.questions.length,
            'duration_seconds': duration.inSeconds,
            if (widget.sessionId != null) 'session_id': widget.sessionId,
            if (widget.examId != null) 'exam_id': widget.examId,
            if (widget.subject != null) 'subject': widget.subject,
            if (widget.topic != null) 'topic': widget.topic,
          });
      widget.onDeckCompleted();
    }
  }

  void _previousQuestion() async {
    if (_currentQuestionIndex > 0) {
      _goToIndex(_currentQuestionIndex - 1);
    }
  }

  int? _indexForId(String id) {
    for (var i = 0; i < widget.questions.length; i++) {
      final q = widget.questions[i];
      final qid = (q['id'] ?? q['questionId'] ?? q['uid'])?.toString();
      if (qid != null && qid == id) return i;
    }
    return null;
  }

  bool _goToIndex(int idx) {
    if (idx < 0 || idx >= widget.questions.length) return false;
    if (idx == _currentQuestionIndex) return true;

    () async {
      await SoundService().playPageTurn();
    }();

    _slideController.reset();
    _fadeController.reset();

    setState(() {
      _currentQuestionIndex = idx;
      if (widget.timePerQuestion != null) {
        _timeRemaining = widget.timePerQuestion;
        _questionStartTime = DateTime.now();
      }
    });

    _slideController.forward();
    _fadeController.forward();
    if (widget.timePerQuestion != null) {
      _startTimer();
    }
    widget.onQuestionChanged?.call(_currentQuestionIndex + 1);
    return true;
  }

  bool _jumpToIndex(int oneBased) {
    return _goToIndex(oneBased - 1);
  }

  bool _jumpToId(String id) {
    final idx = _indexForId(id);
    if (idx == null) return false;
    return _goToIndex(idx);
  }

  void _flipCard() async {
    if (!widget.allowFlip) return;

    setState(() {
      _questionFlipped[_currentQuestionIndex] =
          !(_questionFlipped[_currentQuestionIndex] ?? false);
    });

    // Play appropriate flip sound and haptic feedback
    if (_questionFlipped[_currentQuestionIndex] ?? false) {
      await SoundService().playCardFlip();
    } else {
      await SoundService().playCardFlipBack();
    }

    // Log flip event
    // ignore: unawaited_futures
    _analytics
        .logEvent(eventName: AnalyticsEvents.flashcardCardFlipped, parameters: {
      'mode': widget.mode,
      'question_index': _currentQuestionIndex + 1,
      'flipped': _questionFlipped[_currentQuestionIndex] ?? false,
      if (widget.sessionId != null) 'session_id': widget.sessionId,
      if (widget.examId != null) 'exam_id': widget.examId,
      if (widget.subject != null) 'subject': widget.subject,
      if (widget.topic != null) 'topic': widget.topic,
    });
  }

  Map<String, dynamic> _convertQuestion(Map<String, dynamic> question) {
    // Convert any question format to our standard format
    final questionText =
        question['question'] ?? question['text'] ?? 'Question not available';
    final options = question['options'] ?? question['choices'] ?? [];
    final correctAnswer =
        question['correctAnswer'] ?? question['answer'] ?? question['correct'];
    final explanation = question['explanation'] ?? question['rationale'];
    final hint = question['hint'] ?? question['clue'];
    final difficulty = question['difficulty'] ?? 'medium';

    // Concept-test fields (LEARN-THEN-TEST model)
    final concept = question['concept'] ?? question['title'];
    final conceptNotes =
        question['conceptNotes'] ?? question['front'] ?? question['notes'];
    final example = question['example'] ?? question['practicalExample'];
    final correctAnswerIndex = question['correctAnswerIndex'];

    // Determine if this is a concept-test flashcard
    final isConceptTest = question['isConceptTest'] == true ||
        question['type'] == 'concept_test' ||
        conceptNotes != null;

    // Ensure options is a list of strings
    List<String> optionStrings = [];
    if (options is List) {
      for (final option in options) {
        if (option is String) {
          optionStrings.add(option);
        } else if (option is Map) {
          optionStrings
              .add(option['text'] ?? option['value'] ?? option.toString());
        } else {
          optionStrings.add(option.toString());
        }
      }
    }

    // Ensure we have at least 2 options (convert to multiple choice if needed)
    if (optionStrings.length < 2) {
      if (correctAnswer != null) {
        optionStrings = [correctAnswer.toString(), 'False', 'Not sure', 'Skip'];
      } else {
        optionStrings = ['Option A', 'Option B', 'Option C', 'Option D'];
      }
    }

    return {
      'question': questionText,
      'options': optionStrings,
      'correctAnswer': correctAnswer?.toString(),
      'explanation': explanation?.toString(),
      'hint': hint?.toString(),
      'difficulty': difficulty.toString(),
      // Pass through diagram data (Imagen 3 generated)
      'diagramData': question['diagramData']?.toString(),
      'diagramMimeType': question['diagramMimeType']?.toString(),
      'diagramPrompt': question['diagramPrompt']?.toString(),
      // Pass through recycling metadata
      'timesReused': question['timesReused'],
      'isVariation': question['isVariation'],
      'variationNumber': question['variationNumber'],
      // Concept-test fields (LEARN-THEN-TEST model)
      'isConceptTest': isConceptTest,
      'concept': concept?.toString(),
      'conceptNotes': conceptNotes?.toString(),
      'example': example?.toString(),
      'correctAnswerIndex': correctAnswerIndex,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(
        child: Text('No questions available'),
      );
    }

    final currentQuestionData =
        _convertQuestion(widget.questions[_currentQuestionIndex]);
    final isAnswered = _questionAnswered[_currentQuestionIndex] ?? false;
    final isFlipped = _questionFlipped[_currentQuestionIndex] ?? false;
    final userAnswer = _userAnswers[_currentQuestionIndex];

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildProgressBar(),
          SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: UniversalQuestionFlashcard(
                question: currentQuestionData['question'],
                options: currentQuestionData['options'],
                correctAnswer: currentQuestionData['correctAnswer'],
                explanation: currentQuestionData['explanation'],
                hint: currentQuestionData['hint'],
                difficulty: currentQuestionData['difficulty'],
                questionNumber: _currentQuestionIndex + 1,
                totalQuestions: widget.questions.length,
                timeRemaining: _timeRemaining,
                onAnswerSelected: (answer) =>
                    _submitAnswer(answer, _currentQuestionIndex),
                isAnswered: isAnswered,
                selectedAnswer: userAnswer,
                showCorrectAnswer: isAnswered && widget.showExplanations,
                onFlip: widget.allowFlip ? _flipCard : null,
                isFlipped: isFlipped,
                mode: widget.mode,
                allowFlip: widget.allowFlip,
                // Diagram data (Imagen 3 generated illustrations)
                diagramData: currentQuestionData['diagramData'] as String?,
                diagramMimeType:
                    currentQuestionData['diagramMimeType'] as String?,
                diagramPrompt: currentQuestionData['diagramPrompt'] as String?,
                // Recycling metadata
                timesReused: currentQuestionData['timesReused'] as int?,
                isVariation: currentQuestionData['isVariation'] as bool?,
                variationNumber: currentQuestionData['variationNumber'] as int?,
                // Concept-test fields (LEARN-THEN-TEST model)
                isConceptTest:
                    currentQuestionData['isConceptTest'] as bool? ?? false,
                concept: currentQuestionData['concept'] as String?,
                conceptNotes: currentQuestionData['conceptNotes'] as String?,
                example: currentQuestionData['example'] as String?,
                correctAnswerIndex:
                    currentQuestionData['correctAnswerIndex'] as int?,
              ),
            ),
          ),
          _buildNavigationControls(),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Q ${_currentQuestionIndex + 1}/${widget.questions.length}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${((_currentQuestionIndex + 1) / widget.questions.length * 100).round()}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _getModeColor(),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / widget.questions.length,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(_getModeColor()),
            minHeight: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: _currentQuestionIndex > 0 ? _previousQuestion : null,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Prev', style: TextStyle(fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[600],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          if (widget.allowFlip)
            ElevatedButton.icon(
              onPressed: _flipCard,
              icon: Icon(
                _questionFlipped[_currentQuestionIndex] ?? false
                    ? Icons.flip
                    : Icons.flip_camera_ios,
                size: 16,
              ),
              label: Text(
                _questionFlipped[_currentQuestionIndex] ?? false ? 'Q' : 'A',
                style: const TextStyle(fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[600],
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ElevatedButton.icon(
            onPressed: _currentQuestionIndex < widget.questions.length - 1
                ? _nextQuestion
                : null,
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('Next', style: TextStyle(fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _getModeColor(),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getModeColor() {
    switch (widget.mode) {
      case 'battle':
        return Colors.deepPurple;
      case 'exam':
        return Colors.orange;
      case 'practice':
        return Colors.blue;
      case 'study':
      default:
        return Colors.green;
    }
  }
}
