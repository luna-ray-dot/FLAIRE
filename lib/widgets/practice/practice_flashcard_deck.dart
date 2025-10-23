import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/enhanced_battle.dart';
import 'practice_flashcard.dart';

class PracticeFlashcardDeck extends StatefulWidget {

  const PracticeFlashcardDeck({
    super.key,
    required this.questions,
    this.timePerQuestion,
    required this.onAnswerSubmitted,
    required this.onDeckCompleted,
    this.showExplanations = true,
    this.allowFlip = true,
    this.isPracticeMode = true,
  });
  final List<BattleQuestion> questions;
  final Duration? timePerQuestion;
  final Function(String, int) onAnswerSubmitted;
  final Function() onDeckCompleted;
  final bool showExplanations;
  final bool allowFlip;
  final bool isPracticeMode;

  @override
  State<PracticeFlashcardDeck> createState() => _PracticeFlashcardDeckState();
}

class _PracticeFlashcardDeckState extends State<PracticeFlashcardDeck>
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
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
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

  void _submitAnswer(String answer, int questionIndex) {
    if (_questionAnswered[questionIndex]!) return;
    
    setState(() {
      _userAnswers[questionIndex] = answer;
      _questionAnswered[questionIndex] = true;
    });

    HapticFeedback.mediumImpact();
    widget.onAnswerSubmitted(answer, questionIndex);

    // Auto-advance after a short delay in practice mode
    if (widget.isPracticeMode) {
      Future.delayed(const Duration(milliseconds: 2000), () {
        if (mounted) {
          _nextQuestion();
        }
      });
    }
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < widget.questions.length - 1) {
      _slideController.reset();
      _fadeController.reset();
      
      setState(() {
        _currentQuestionIndex++;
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
    } else {
      widget.onDeckCompleted();
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _slideController.reset();
      _fadeController.reset();
      
      setState(() {
        _currentQuestionIndex--;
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
    }
  }

  void _flipCard() {
    if (!widget.allowFlip) return;
    
    setState(() {
      _questionFlipped[_currentQuestionIndex] = 
          !(_questionFlipped[_currentQuestionIndex] ?? false);
    });
    
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(
        child: Text('No questions available'),
      );
    }

    final currentQuestion = widget.questions[_currentQuestionIndex];
    final isAnswered = _questionAnswered[_currentQuestionIndex] ?? false;
    final isFlipped = _questionFlipped[_currentQuestionIndex] ?? false;
    final userAnswer = _userAnswers[_currentQuestionIndex];

    return Column(
      children: [
        _buildProgressBar(),
        Expanded(
          child: SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: PracticeFlashcard(
                question: currentQuestion,
                questionNumber: _currentQuestionIndex + 1,
                totalQuestions: widget.questions.length,
                timeRemaining: _timeRemaining,
                onAnswerSelected: (answer) => _submitAnswer(answer, _currentQuestionIndex),
                isAnswered: isAnswered,
                selectedAnswer: userAnswer,
                showCorrectAnswer: isAnswered && widget.showExplanations,
                onFlip: widget.allowFlip ? _flipCard : null,
                isFlipped: isFlipped,
                isPracticeMode: widget.isPracticeMode,
              ),
            ),
          ),
        ),
        _buildNavigationControls(),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${widget.questions.length}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${((_currentQuestionIndex + 1) / widget.questions.length * 100).round()}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / widget.questions.length,
            backgroundColor: Colors.grey[300],
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
            minHeight: 8,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ElevatedButton.icon(
            onPressed: _currentQuestionIndex > 0 ? _previousQuestion : null,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Previous'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[600],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
          if (widget.allowFlip)
            ElevatedButton.icon(
              onPressed: _flipCard,
              icon: Icon(_questionFlipped[_currentQuestionIndex] ?? false 
                  ? Icons.flip : Icons.flip_camera_ios),
              label: Text(_questionFlipped[_currentQuestionIndex] ?? false 
                  ? 'Show Question' : 'Show Answer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ElevatedButton.icon(
            onPressed: _currentQuestionIndex < widget.questions.length - 1 
                ? _nextQuestion 
                : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
