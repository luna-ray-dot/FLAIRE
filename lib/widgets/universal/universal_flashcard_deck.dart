import 'dart:async';
import 'package:flutter/material.dart';
import 'universal_question_flashcard.dart';
import 'swipeable_flashcard_wrapper.dart';
import 'flashcard_animations.dart';
import '../../services/sound_service.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../services/flashcard_position_service.dart';
import '../../core/events/app_event_bus.dart';

/// Controller to imperatively control a UniversalFlashcardDeck instance.
class UniversalFlashcardDeckController {
  bool Function(int oneBased)? _jumpToIndexImpl;
  bool Function(String id)? _jumpToIdImpl;
  bool Function(int index)? _isCardFlippedImpl;

  bool get isAttached => _jumpToIndexImpl != null;

  /// Jump to a specific 1-based question index.
  bool jumpToIndex(int oneBasedIndex) {
    return _jumpToIndexImpl?.call(oneBasedIndex) ?? false;
  }

  /// Jump to a question by its source identifier (expects 'id' in questions).
  bool jumpToId(String id) {
    return _jumpToIdImpl?.call(id) ?? false;
  }

  /// Check if a card is currently flipped (0-based index).
  bool isCardFlipped(int zeroBasedIndex) {
    return _isCardFlippedImpl?.call(zeroBasedIndex) ?? false;
  }

  void _attach({
    required bool Function(int oneBased) jumpIndex,
    required bool Function(String id) jumpId,
    required bool Function(int index) isCardFlipped,
  }) {
    _jumpToIndexImpl = jumpIndex;
    _jumpToIdImpl = jumpId;
    _isCardFlippedImpl = isCardFlipped;
  }

  void _detach() {
    _jumpToIndexImpl = null;
    _jumpToIdImpl = null;
    _isCardFlippedImpl = null;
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
    this.highlightStart = -1,
    this.highlightEnd = -1,
    this.currentTtsText = '',
    this.onTextTap,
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
  // TTS Highlighting
  final int highlightStart;
  final int highlightEnd;
  final String currentTtsText;
  final Function(int position)? onTextTap;

  @override
  State<UniversalFlashcardDeck> createState() => _UniversalFlashcardDeckState();
}

class _UniversalFlashcardDeckState extends State<UniversalFlashcardDeck>
    with WidgetsBindingObserver {
  int _currentQuestionIndex = 0;

  final Map<int, String> _userAnswers = {};
  final Map<int, bool> _questionFlipped = {};
  final Map<int, bool> _questionAnswered = {};
  final Map<int, bool> _questionAnsweredCorrectly =
      {}; // Track which cards were answered correctly (for XP prevention)

  Duration? _timeRemaining;
  DateTime? _questionStartTime;
  Timer? _timer;
  Timer? _autoAdvanceTimer; // Timer for auto-advancing after correct answer
  bool _isAutoAdvancing = false; // Track if auto-advance is in progress
  bool _showCheckmark = false; // Show checkmark animation
  bool _showShake = false; // Show shake animation
  late DateTime _deckStartTime;
  final AnalyticsService _analytics = AnalyticsService();
  final FlashcardPositionService _positionService = FlashcardPositionService();

  @override
  void initState() {
    super.initState();

    // 🔄 Register app lifecycle observer for background save
    WidgetsBinding.instance.addObserver(this);

    // Restore saved position if available
    _restoreSavedPosition();

    if (widget.timePerQuestion != null) {
      _timeRemaining = widget.timePerQuestion;
      _questionStartTime = DateTime.now();
      _startTimer();
    }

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
      isCardFlipped: (index) => _questionFlipped[index] ?? false,
    );
  }

  /// Restore the saved flashcard position from local storage
  Future<void> _restoreSavedPosition() async {
    if (widget.sessionId == null) return;

    try {
      await _positionService.init();
      final savedPosition = await _positionService.getPosition(
        lessonId: widget.sessionId!,
      );

      if (savedPosition != null && savedPosition < widget.questions.length) {
        if (mounted) {
          setState(() {
            _currentQuestionIndex = savedPosition;
          });
        }
      }
    } catch (e) {
      // Silently fail - just start from beginning if restore fails
      debugPrint('Failed to restore flashcard position: $e');
    }
  }

  @override
  void dispose() {
    // 🔄 Unregister app lifecycle observer
    WidgetsBinding.instance.removeObserver(this);

    // Save position before disposing
    _saveCurrentPosition();

    // Detach controller
    widget.controller?._detach();
    _timer?.cancel();
    _autoAdvanceTimer?.cancel();
    super.dispose();
  }

  /// 🔄 Handle app lifecycle changes to save position when app goes to background
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Save position when app goes to background or is paused
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      debugPrint('📱 App lifecycle: $state - Saving flashcard position');
      _saveCurrentPosition();
    }
  }

  @override
  void didUpdateWidget(covariant UniversalFlashcardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(
        jumpIndex: _jumpToIndex,
        jumpId: _jumpToId,
        isCardFlipped: (index) => _questionFlipped[index] ?? false,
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
    if (_questionAnswered[_currentQuestionIndex] != true) {
      _submitAnswer('', _currentQuestionIndex);
    }
  }

  void _submitAnswer(String answer, int questionIndex) async {
    if (_questionAnswered[questionIndex] == true) return;

    setState(() {
      _userAnswers[questionIndex] = answer;
      _questionAnswered[questionIndex] = true;
    });

    // Play appropriate sound and haptic feedback based on answer correctness
    final currentQuestion = widget.questions[questionIndex];

    // 🐛 FIX #1: Improved answer validation with type safety and trimming
    final correctAnswer =
        (currentQuestion['correctAnswer'] ?? '').toString().trim();
    final userAnswer = answer.trim();

    // Support both correctAnswer (text) and correctAnswerIndex (number)
    bool isCorrect = false;
    if (correctAnswer.isNotEmpty) {
      // Case-insensitive comparison for text answers
      isCorrect = userAnswer.toLowerCase() == correctAnswer.toLowerCase();
    } else if (currentQuestion['correctAnswerIndex'] != null) {
      // For index-based answers, compare with option at that index
      final correctIndex = currentQuestion['correctAnswerIndex'] as int;
      final options = currentQuestion['options'] as List<dynamic>? ?? [];
      if (correctIndex >= 0 && correctIndex < options.length) {
        final correctOption = options[correctIndex].toString().trim();
        isCorrect = userAnswer.toLowerCase() == correctOption.toLowerCase();
      }
    }

    print(
        '🔍 DEBUG: answer="$userAnswer", correctAnswer="$correctAnswer", isCorrect=$isCorrect');

    // 🐛 FIX: Prevent duplicate XP - only mark as answered correctly once
    final bool alreadyAwardedXP =
        _questionAnsweredCorrectly[questionIndex] ?? false;
    if (isCorrect && !alreadyAwardedXP) {
      _questionAnsweredCorrectly[questionIndex] = true;
      await SoundService().playCorrectAnswer();
    } else if (!isCorrect) {
      await SoundService().playIncorrectAnswer();
    } else {
      // Correct but already awarded XP - play lighter feedback
      await SoundService().playCorrectAnswer();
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
      rating: isCorrect ? 'easy' : 'again', // 🐛 FIX: Use SRS ratings
      wasCorrect: isCorrect,
      subject: widget.subject ?? 'unknown',
      topic: widget.topic ?? 'unknown',
      responseTime: responseTime,
    ));

    // 🐛 FIX: Only call onAnswerSubmitted if XP not already awarded
    if (!alreadyAwardedXP) {
      widget.onAnswerSubmitted(answer, questionIndex);
    }

    // 🚀 NEW: Auto-advance logic with animations
    if (widget.autoAdvance) {
      if (isCorrect) {
        // ✅ Correct answer: Show checkmark + Start auto-advance timer (1.5s)
        setState(() {
          _showCheckmark = true;
          _isAutoAdvancing = true;
        });

        _autoAdvanceTimer?.cancel(); // Cancel any existing timer
        _autoAdvanceTimer = Timer(const Duration(milliseconds: 1500), () {
          if (mounted && _isAutoAdvancing) {
            setState(() {
              _showCheckmark = false;
              _isAutoAdvancing = false;
            });
            _nextQuestion();
          }
        });
      } else {
        // ❌ Wrong answer: Show shake animation + Stay on card
        setState(() {
          _showShake = true;
        });

        // Hide shake after animation completes
        Timer(const Duration(milliseconds: 400), () {
          if (mounted) {
            setState(() {
              _showShake = false;
            });
          }
        });

        // Cancel any auto-advance timer
        _autoAdvanceTimer?.cancel();
        setState(() {
          _isAutoAdvancing = false;
        });
      }
    }
  }

  void _nextQuestion() async {
    // Cancel auto-advance timer if user manually navigates
    _autoAdvanceTimer?.cancel();
    setState(() {
      _isAutoAdvancing = false;
    });

    // Block navigation until answer is submitted
    final isAnswered = _questionAnswered[_currentQuestionIndex] ?? false;
    if (!isAnswered) {
      // Show message that user must answer first
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please answer the question before proceeding'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (_currentQuestionIndex < widget.questions.length - 1) {
      _goToIndex(_currentQuestionIndex + 1);
    } else {
      // Deck completed - clear saved position
      if (widget.sessionId != null) {
        _positionService
            .clearPosition(lessonId: widget.sessionId!)
            .catchError((e) {
          debugPrint('Failed to clear flashcard position: $e');
        });
      }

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
    // Cancel auto-advance timer if user manually navigates
    _autoAdvanceTimer?.cancel();
    setState(() {
      _isAutoAdvancing = false;
    });

    // Allow going back to review previous cards (up to 3 cards back)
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

    setState(() {
      _currentQuestionIndex = idx;
      // 🐛 FIX #2: Reset to FRONT (concept page) when moving to next card
      _questionFlipped[idx] = false;

      if (widget.timePerQuestion != null) {
        _timeRemaining = widget.timePerQuestion;
        _questionStartTime = DateTime.now();
      }
    });

    if (widget.timePerQuestion != null) {
      _startTimer();
    }
    widget.onQuestionChanged?.call(_currentQuestionIndex + 1);

    // Save position after each card change
    _saveCurrentPosition();

    return true;
  }

  /// Save the current flashcard position to local storage
  void _saveCurrentPosition() {
    if (widget.sessionId == null) return;

    // Save asynchronously without blocking UI
    _positionService
        .savePosition(
      lessonId: widget.sessionId!,
      currentIndex: _currentQuestionIndex,
    )
        .catchError((e) {
      debugPrint('Failed to save flashcard position: $e');
    });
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

    final wasFlipped = _questionFlipped[_currentQuestionIndex] ?? false;

    setState(() {
      _questionFlipped[_currentQuestionIndex] = !wasFlipped;

      // 🐛 FIX: Reset answered state when flipping BACK to concept (front)
      // This allows user to read concept again and re-answer the question
      if (wasFlipped) {
        // Was on back (question), now flipping to front (concept)
        _questionAnswered[_currentQuestionIndex] = false;
        _userAnswers.remove(_currentQuestionIndex);
      }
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

    // Check if user answered correctly
    final correctAnswer =
        (currentQuestionData['correctAnswer'] ?? '').toString().trim();
    bool isCorrect = false;
    if (userAnswer != null && correctAnswer.isNotEmpty) {
      isCorrect = userAnswer.toLowerCase() == correctAnswer.toLowerCase();
    } else if (currentQuestionData['correctAnswerIndex'] != null &&
        userAnswer != null) {
      final correctIndex = currentQuestionData['correctAnswerIndex'] as int;
      final options = currentQuestionData['options'] as List<dynamic>? ?? [];
      if (correctIndex >= 0 && correctIndex < options.length) {
        final correctOption = options[correctIndex].toString().trim();
        isCorrect = userAnswer.toLowerCase() == correctOption.toLowerCase();
      }
    }

    // Determine swipe permissions
    final canSwipeLeft = isAnswered && isCorrect; // Only if answered correctly
    final canSwipeRight =
        _currentQuestionIndex > 0; // Can always go back unless first card
    final isFirstCard = _currentQuestionIndex == 0;
    final isLastCard = _currentQuestionIndex == widget.questions.length - 1;

    return Stack(
      children: [
        SwipeableFlashcardWrapper(
          canSwipeLeft: canSwipeLeft,
          canSwipeRight: canSwipeRight,
          onSwipeLeft: _nextQuestion,
          onSwipeRight: _previousQuestion,
          onTap: widget.allowFlip ? _flipCard : () {},
          onLongPress: _showExplanationModal,
          isFirstCard: isFirstCard,
          isLastCard: isLastCard,
          isDuringAnimation:
              _isAutoAdvancing, // Lock gestures during auto-advance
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
            showCorrectAnswer:
                isAnswered && isFlipped && widget.showExplanations,
            onFlip: null, // Managed by wrapper now
            isFlipped: isFlipped,
            mode: widget.mode,
            allowFlip: widget.allowFlip,
            // Diagram data (Imagen 3 generated illustrations)
            diagramData: currentQuestionData['diagramData'] as String?,
            diagramMimeType: currentQuestionData['diagramMimeType'] as String?,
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
            // TTS Highlighting
            highlightStart: widget.highlightStart,
            highlightEnd: widget.highlightEnd,
            currentTtsText: widget.currentTtsText,
            onTextTap: widget.onTextTap,
          ),
        ),

        // Checkmark animation overlay (centered)
        if (_showCheckmark)
          Positioned.fill(
            child: Center(
              child: AnimatedCheckmark(
                size: 120,
                onComplete: () {
                  // Checkmark will auto-hide after timer completes
                },
              ),
            ),
          ),

        // Red flash overlay on wrong answer
        if (_showShake)
          Positioned.fill(
            child: RedFlashOverlay(
              onComplete: () {
                // Flash completes automatically
              },
            ),
          ),
      ],
    );
  }

  void _showExplanationModal() {
    final currentQuestionData =
        _convertQuestion(widget.questions[_currentQuestionIndex]);
    final explanation = currentQuestionData['explanation'];
    final hint = currentQuestionData['hint'];

    if (explanation == null && hint == null) {
      // No explanation available
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No detailed explanation available'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Colors.amber,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Detailed Explanation',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hint != null) ...[
                      const Text(
                        'Hint',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hint,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      if (explanation != null) const SizedBox(height: 20),
                    ],
                    if (explanation != null) ...[
                      const Text(
                        'Explanation',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        explanation,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
