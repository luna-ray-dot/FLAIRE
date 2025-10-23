// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/review_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
// Removed duplicate import of glass_card.dart

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({
    super.key,
    required this.sessionId,
    required this.failedQuestions,
  });
  final String sessionId;
  final List<Map<String, dynamic>> failedQuestions;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen>
    with TickerProviderStateMixin {
  late AnimationController _questionController;
  late AnimationController _progressController;
  final AnalyticsService _analytics = AnalyticsService();

  int _currentQuestionIndex = 0;
  bool _isSessionComplete = false;

  @override
  void initState() {
    super.initState();
    _questionController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final questionIds = widget.failedQuestions
          .map((q) => (q['id'] ?? q['questionId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toList();
      context.read<ReviewProvider>().startReviewSession(
            sessionId: widget.sessionId,
            questionIds: questionIds,
          );
      _questionController.forward();
      _progressController.forward();
    });
  }

  @override
  void dispose() {
    _questionController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Review Session',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => _showExitDialog(),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Consumer<ReviewProvider>(
              builder: (context, reviewProvider, child) {
                if (reviewProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (_isSessionComplete) {
                  return _buildSessionComplete();
                }

                if (_currentQuestionIndex >= widget.failedQuestions.length) {
                  return _buildSessionComplete();
                }

                return GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    child: UniversalFlashcardDeck(
                      questions: widget.failedQuestions,
                      timePerQuestion:
                          null, // No time limit for review sessions
                      sessionId: widget.sessionId,
                      mode: 'study',
                      onAnswerSubmitted: (answer, questionIndex) {
                        _handleAnswerSubmission(answer, questionIndex);
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.flashcardAnswerSubmitted,
                            parameters: {
                              'context': 'review_session',
                              'question_index': questionIndex + 1,
                            });
                      },
                      onDeckCompleted: () {
                        setState(() {
                          _isSessionComplete = true;
                        });
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.reviewSessionCompleted,
                            parameters: {
                              'cards_reviewed': widget.failedQuestions.length,
                            });
                      },
                      showExplanations:
                          true, // Show explanations in review mode
                      allowFlip: true, // Allow flipping in review mode
                      // Use study mode styling for review
                      autoAdvance: true, // Auto-advance in review mode
                      onQuestionChanged: (i) {
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.flashcardQuestionChanged,
                            parameters: {
                              'context': 'review_session',
                              'question_index': i,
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

  // ignore: unused_element
  Widget _buildProgressHeader() {
    final progress =
        (_currentQuestionIndex + 1) / widget.failedQuestions.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${widget.failedQuestions.length}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Review',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _progressController,
            builder: (context, child) {
              return LinearProgressIndicator(
                value: progress * _progressController.value,
                backgroundColor: Colors.grey.withValues(alpha: 0.3),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              );
            },
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildQuestionContent() {
    final question = widget.failedQuestions[_currentQuestionIndex];

    return AnimatedBuilder(
      animation: _questionController,
      builder: (context, child) {
        return Transform.scale(
          scale: _questionController.value,
          child: Opacity(
            opacity: _questionController.value,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Question Card
                  AnimatedCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getDifficultyColor(
                                      question['difficulty'] ?? 'medium'),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  (question['difficulty'] ?? 'medium')
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${question['attemptCount'] ?? 0} attempts',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Question',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.primaryColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            question['question'] ?? 'No question available',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.errorColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    AppTheme.errorColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.close,
                                      color: AppTheme.errorColor,
                                      size: 16,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Your Answer',
                                      style: TextStyle(
                                        color: AppTheme.errorColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  question['userAnswer'] ??
                                      'No answer provided',
                                  style: const TextStyle(
                                    color: AppTheme.errorColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Answer Card
                  AnimatedCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: AppTheme.successColor,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Correct Answer',
                                style: TextStyle(
                                  color: AppTheme.successColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            question['correctAnswer'] ??
                                'No correct answer available',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: AppTheme.successColor,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (question['explanation'] != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.infoColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.lightbulb_outline,
                                        color: AppTheme.infoColor,
                                        size: 16,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Explanation',
                                        style: TextStyle(
                                          color: AppTheme.infoColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    question['explanation'],
                                    style: const TextStyle(
                                      color: AppTheme.infoColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Learning Tips
                  if (question['relatedConcepts'] != null &&
                      (question['relatedConcepts'] as List).isNotEmpty)
                    AnimatedCard(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.school,
                                  color: AppTheme.accentColor,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Related Concepts',
                                  style: TextStyle(
                                    color: AppTheme.accentColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: (question['relatedConcepts'] as List)
                                  .map<Widget>((concept) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentColor
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.accentColor
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Text(
                                    concept,
                                    style: const TextStyle(
                                      color: AppTheme.accentColor,
                                      fontSize: 12,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ignore: unused_element
  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _markAsStillStruggling,
              icon: const Icon(Icons.help_outline),
              label: const Text('Still Struggling'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppTheme.warningColor),
                foregroundColor: AppTheme.warningColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _markAsMastered,
              icon: const Icon(Icons.check_circle),
              label: const Text('I Understand'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionComplete() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.celebration,
              size: 80,
              color: AppTheme.successColor,
            ),
            const SizedBox(height: 24),
            Text(
              'Review Complete!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Great job reviewing your mistakes! You\'ve improved your understanding of these concepts.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check),
                label: const Text('Continue Learning'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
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
        return Colors.grey;
    }
  }

  void _markAsMastered() {
    final question = widget.failedQuestions[_currentQuestionIndex];
    context.read<ReviewProvider>().updateQuestionStatus(
          question['id'],
          'mastered',
        );
    _nextQuestion();
  }

  void _markAsStillStruggling() {
    final question = widget.failedQuestions[_currentQuestionIndex];
    context.read<ReviewProvider>().updateQuestionStatus(
          question['id'],
          'still_struggling',
        );
    _nextQuestion();
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < widget.failedQuestions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
      _questionController.reset();
      _questionController.forward();
    } else {
      setState(() {
        _isSessionComplete = true;
      });
    }
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Review'),
        content: const Text(
            'Are you sure you want to exit? Your progress will be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Exit review
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }

  void _handleAnswerSubmission(String answer, int questionIndex) {
    // Handle answer submission for review sessions
    // This can be used to track review progress or update analytics
    print('Review answer submitted: $answer for question $questionIndex');
  }
}
