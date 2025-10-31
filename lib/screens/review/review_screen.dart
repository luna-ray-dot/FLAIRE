// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/review_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';

/// Review Screen for failed questions
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  // Index kept for potential future use with deck callbacks
  // ignore: unused_field
  final int _currentQuestionIndex = 0;
  final Map<String, String> _reviewAnswers = {};
  // ignore: unused_field
  bool _isSubmitting = false; // kept for potential UI feedback

  @override
  void initState() {
    super.initState();
    _loadFailedQuestions();
  }

  Future<void> _loadFailedQuestions() async {
    await context.read<ReviewProvider>().loadFailedQuestions();
  }

  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GradientScaffold(
          appBar: AppBar(
            title: Text(
              'Review Failed Questions',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: Colors.white,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: _loadFailedQuestions,
              ),
            ],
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

                    if (reviewProvider.failedQuestions.isEmpty) {
                      return _buildNoFailedQuestions();
                    }

                    return GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.spacingM),
                        child: UniversalFlashcardDeck(
                          questions: reviewProvider.failedQuestions
                              .map((fq) => {
                                    'id': fq.id,
                                    'question': fq.question,
                                    'options': <String>[],
                                    'correctAnswer': fq.correctAnswer,
                                    'explanation': fq.explanation,
                                  })
                              .toList(),
                          timePerQuestion:
                              null, // No time limit for review sessions
                          onAnswerSubmitted: (answer, questionIndex) {
                            final question =
                                reviewProvider.failedQuestions[questionIndex];
                            setState(() {
                              _reviewAnswers[question.id] = answer;
                            });
                            // ignore: unawaited_futures
                            _analytics.logEvent(
                                eventName:
                                    AnalyticsEvents.flashcardAnswerSubmitted,
                                parameters: {
                                  'context': 'review',
                                  'question_index': questionIndex + 1,
                                  'question_id': question.id,
                                });
                          },
                          onDeckCompleted: () {
                            // ignore: unawaited_futures
                            _analytics.logEvent(
                                eventName:
                                    AnalyticsEvents.reviewSessionCompleted,
                                parameters: {
                                  'cards_reviewed':
                                      reviewProvider.failedQuestions.length,
                                });
                            _completeReview();
                          },
                          showExplanations:
                              true, // Show explanations in review mode
                          allowFlip: true, // Allow flipping in review mode
                          mode: 'study', // Use study mode styling for review
                          autoAdvance: true, // Auto-advance in review mode
                          onQuestionChanged: (i) {
                            // ignore: unawaited_futures
                            _analytics.logEvent(
                                eventName:
                                    AnalyticsEvents.flashcardQuestionChanged,
                                parameters: {
                                  'context': 'review',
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
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.reviewRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildNoFailedQuestions() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 64,
                    color: AppTheme.successColor,
                  ),
                  const SizedBox(height: AppTheme.spacingL),
                  Text(
                    'No Failed Questions',
                    style: AppTheme.headline5.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingM),
                  Text(
                    'Great job! You haven\'t failed any questions yet. Keep up the excellent work!',
                    style: AppTheme.bodyLarge.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spacingXL),
                  ElevatedButton(
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.examsRoute);
                    },
                    child: const Text('Take Practice Exam'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Removed unused bottom actions (navigation handled by universal deck)

  // Navigation is handled by UniversalFlashcardDeck; index retained for potential future use

  Future<void> _completeReview() async {
    if (_reviewAnswers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Please review at least one question before completing'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final reviewProvider = context.read<ReviewProvider>();
    final result = await reviewProvider.submitReviewAnswers(
      sessionId: 'review-${DateTime.now().millisecondsSinceEpoch}',
      answers: _reviewAnswers.entries
          .map((e) => {
                'questionId': e.key,
                'answer': e.value,
              })
          .toList(),
    );

    if (result.isSuccess && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Review completed! You reviewed ${_reviewAnswers.length} questions.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Failed to complete review'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }

    setState(() {
      _isSubmitting = false;
    });
  }
}
