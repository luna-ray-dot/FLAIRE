import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../services/practice_mode_service.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
// duplicate import removed

class PracticeSessionScreen extends StatefulWidget {
  const PracticeSessionScreen({super.key, required this.session});
  final PracticeSession session;

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  Timer? _timer;
  int _timeRemaining = 0;
  String? _selectedAnswer;
  bool _isSubmitting = false;
  final AnalyticsService _analytics = AnalyticsService();

  @override
  void initState() {
    super.initState();
    if (widget.session.isTimed && widget.session.timeLimit != null) {
      _timeRemaining = widget.session.timeLimit!;
      _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_timeRemaining > 0) {
        setState(() => _timeRemaining--);
      } else {
        _autoSubmit();
      }
    });
  }

  void _autoSubmit() {
    _timer?.cancel();
    _selectedAnswer = '';
    _submitAnswer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Practice Session',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _showExitDialog,
        ),
        actions: [
          if (widget.session.isTimed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: Text(_formatTime(_timeRemaining))),
            ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Consumer<EnhancedBattleProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final currentQuestion = widget.session.currentQuestion;
                if (currentQuestion == null) {
                  return _buildSessionComplete();
                }

                return GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    child: UniversalFlashcardDeck(
                      questions: [
                        {
                          'id': currentQuestion.id,
                          'question': currentQuestion.question,
                          'options': currentQuestion.options,
                          'correctAnswer': currentQuestion.correctAnswer,
                          'explanation': currentQuestion.explanation,
                          'hint': currentQuestion.hint,
                          'difficulty': currentQuestion.difficulty.name,
                        }
                      ],
                      sessionId: widget.session.id,
                      subject: currentQuestion.subject,
                      mode: 'practice',
                      timePerQuestion: widget.session.isTimed &&
                              widget.session.timeLimit != null
                          ? Duration(seconds: widget.session.timeLimit!)
                          : null,
                      onAnswerSubmitted: (answer, _) {
                        _selectedAnswer = answer;
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.practiceAnswerSubmitted,
                            parameters: {
                              'session_id': widget.session.id,
                            });
                        _submitAnswer();
                      },
                      onDeckCompleted: () {
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.practiceSessionCompleted,
                            parameters: {
                              'session_id': widget.session.id,
                            });
                        _completeSession();
                      },
                      showExplanations: widget.session.showExplanations,
                      allowFlip: true,
                      autoAdvance: true,
                      onQuestionChanged: (i) {
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.flashcardQuestionChanged,
                            parameters: {
                              'context': 'practice',
                              'question_index': i,
                              'session_id': widget.session.id,
                            });
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionComplete() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 80, color: Colors.green),
          SizedBox(height: 16),
          Text('Practice Session Complete!', style: TextStyle(fontSize: 20)),
        ],
      ),
    );
  }

  void _submitAnswer() async {
    if (_selectedAnswer == null || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final provider = context.read<EnhancedBattleProvider>();
    final error = await provider.submitPracticeAnswer(
      sessionId: widget.session.id,
      answer: _selectedAnswer!,
      timeSpent: widget.session.isTimed
          ? (widget.session.timeLimit! - _timeRemaining)
          : 0,
    );

    if (!mounted) return;
    if (error == null) {
      setState(() {
        _selectedAnswer = null;
        _isSubmitting = false;
      });
    } else {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _completeSession() async {
    final provider = context.read<EnhancedBattleProvider>();
    final result = await provider.completePracticeSession(widget.session.id);
    if (!mounted) return;
    if (result != null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Session completed! Score: ${result.percentage.toStringAsFixed(1)}%')),
      );
    }
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Exit Practice Session'),
        content: const Text(
            'Are you sure you want to exit? Your progress will be saved.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
