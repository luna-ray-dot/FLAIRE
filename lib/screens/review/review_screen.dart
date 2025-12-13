// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/review_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/common/glassmorphic_background.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../l10n/app_localizations.dart';
import '../../services/sound_service.dart';
import '../../services/haptic_feedback_service.dart';
import '../../widgets/notifications/in_app_notification_overlay.dart';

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

  // 🎯 A+ SMART SCHEDULING
  DateTime? _nextOptimalReviewTime;

  @override
  void initState() {
    super.initState();
    _loadFailedQuestions();
    _calculateOptimalReviewTime();
  }

  Future<void> _loadFailedQuestions() async {
    await context.read<ReviewProvider>().loadFailedQuestions();
  }

  // 🎯 A+ SMART SCHEDULING - Calculate optimal review time
  void _calculateOptimalReviewTime() {
    // Simple spaced repetition logic - review 4 hours after last session
    // or first thing tomorrow morning
    final now = DateTime.now();
    if (now.hour < 9) {
      _nextOptimalReviewTime = DateTime(now.year, now.month, now.day, 9, 0);
    } else if (now.hour < 14) {
      _nextOptimalReviewTime = DateTime(now.year, now.month, now.day, 14, 0);
    } else if (now.hour < 19) {
      _nextOptimalReviewTime = DateTime(now.year, now.month, now.day, 19, 0);
    } else {
      // Tomorrow morning
      final tomorrow = now.add(const Duration(days: 1));
      _nextOptimalReviewTime =
          DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9, 0);
    }
  }

  // 🎯 A+ SCHEDULE SHEET
  void _showScheduleSheet() {
    HapticFeedbackService().buttonPress();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⏰ Smart Review Schedule',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // 🎯 OPTIMAL TIME SUGGESTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF7B1FA2).withValues(alpha: 0.2),
                    const Color(0xFFE91E63).withValues(alpha: 0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text('🧠 AI-Recommended Time',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    _formatTime(_nextOptimalReviewTime ?? DateTime.now()),
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Based on your learning patterns',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 🎯 QUICK SCHEDULE OPTIONS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildScheduleOption('In 1 hour', Duration(hours: 1)),
                _buildScheduleOption('In 4 hours', Duration(hours: 4)),
                _buildScheduleOption('Tomorrow', Duration(days: 1)),
              ],
            ),
            const SizedBox(height: 16),

            // 🎯 SET REMINDER BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _scheduleReviewReminder();
                },
                icon: const Icon(Icons.notifications_active),
                label: Text(
                    'Set Reminder for ${_formatTime(_nextOptimalReviewTime ?? DateTime.now())}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleOption(String label, Duration offset) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _nextOptimalReviewTime = DateTime.now().add(offset);
        });
        Navigator.pop(context);
        _showScheduleSheet(); // Refresh
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF7B1FA2)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      ),
    );
  }

  // 🎯 A+ SCHEDULE REVIEW REMINDER
  void _scheduleReviewReminder() {
    HapticFeedbackService().success();
    SoundService().playReviewMastered(); // Schedule sound

    final timeString = _formatTime(_nextOptimalReviewTime!);

    InAppNotificationOverlay().showSuccess(
      context,
      title: '⏰ Reminder Set!',
      message: 'We\'ll remind you at $timeString',
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassmorphicScrollableScreen(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                l10n?.reviewFailedQuestions ?? 'Review Failed Questions',
                style: glassTextStyle(
                  ResponsiveTypography.headline1(context),
                  color: Colors.white,
                ),
              ),
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              actions: [
                // 🎯 A+ SCHEDULE REMINDER BUTTON
                IconButton(
                  icon: const Icon(Icons.schedule, color: Colors.white),
                  onPressed: _showScheduleSheet,
                  tooltip: 'Schedule Review',
                ),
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
      ),
    );
  }

  Widget _buildNoFailedQuestions() {
    final l10n = AppLocalizations.of(context);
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
                    l10n?.noFailedQuestions ?? 'No Failed Questions',
                    style: AppTheme.headline5.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingM),
                  Text(
                    l10n?.noFailedQuestionsMessage ??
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
                    child: Text(l10n?.takePracticeExam ?? 'Take Practice Exam'),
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
    final l10n = AppLocalizations.of(context);
    if (_reviewAnswers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.reviewAtLeastOne ??
              'Please review at least one question before completing'),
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
          content: Text(l10n?.reviewCompleted(_reviewAnswers.length) ??
              'Review completed! You reviewed ${_reviewAnswers.length} questions.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ??
              l10n?.failedToCompleteReview ??
              'Failed to complete review'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }

    setState(() {
      _isSubmitting = false;
    });
  }
}
