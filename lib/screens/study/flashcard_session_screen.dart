// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../providers/study_provider.dart';
import '../../providers/lesson_progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/analytics_service.dart';
import '../../services/audio_learning_service.dart';
import '../../services/ai/ai_router.dart';
import '../../services/ai/ai_backend.dart';
import '../../services/ai/openai_backend.dart';
import '../../services/ai/gemini_backend.dart';
import '../../services/ai/claude_backend.dart';
import '../../services/user_presence_service.dart';
import '../../config/environment_config.dart';
import '../../services/chatgpt_service_v2.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_events.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/flashcard.dart' as srs_model;
import '../marketplace/publish_screen.dart';
import '../../services/flashcard_queue_service.dart';
import '../../widgets/study/lesson_progress_widgets.dart';
import '../../utils/logger.dart';
import '../../services/haptic_feedback_service.dart';
import '../../widgets/notifications/in_app_notification_overlay.dart';
import '../../services/sound_service.dart';

/// Flashcard Session Screen for studying with flashcards
class FlashcardSessionScreen extends StatefulWidget {
  const FlashcardSessionScreen({
    super.key,
    required this.sessionId,
    required this.subjectId,
    required this.subject,
    required this.topic,
  });
  final String sessionId;
  final String subjectId; // The actual subject/course ID for loading flashcards
  final String subject; // The display name of the subject
  final String topic;

  @override
  State<FlashcardSessionScreen> createState() => _FlashcardSessionScreenState();
}

class _FlashcardSessionScreenState extends State<FlashcardSessionScreen> {
  final Map<String, String> _ratings = {};
  int _currentIndex = 1; // 1-based index for display
  final AnalyticsService _analytics = AnalyticsService();
  final AudioLearningService _audio = AudioLearningService();
  final UniversalFlashcardDeckController _deckController =
      UniversalFlashcardDeckController();
  late final AIRouter _aiRouter;
  late final bool _aiEnabled;

  // Queue service
  final FlashcardQueueService _queueService = FlashcardQueueService();

  // Queue state
  int _answeredCount = 0;
  int _totalQueueCards = 0;
  bool _loadingQueue = false;

  // XP animation state
  bool _showingXpGain = false;
  int _xpGained = 0;

  // 🎯 PROACTIVE AI HELP SYSTEM - A+ Enhancement
  int _consecutiveWrongAnswers = 0;
  bool _showingAIHelpOffer = false;
  static const int _wrongAnswerThreshold = 2; // Offer help after 2 wrong

  @override
  void initState() {
    super.initState();

    // ✅ Set studying presence status
    final userId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      UserPresenceService().setStudying(userId, widget.subject);
      Logger.info('Set presence to studying: ${widget.subject}');
    }

    // No animations required for UniversalFlashcardDeck usage here
    // Initialize AI router with configured backends
    final backends = <AIBackend>[];

    final openaiKey = EnvironmentConfig.openAIApiKey; // '' in dev if missing
    backends.add(OpenAIBackend(ChatGPTServiceV2(apiKey: openaiKey)));

    final geminiKey = EnvironmentConfig.geminiApiKey;
    if (geminiKey.isNotEmpty) {
      backends.add(GeminiBackend(apiKey: geminiKey));
    }

    final claudeKey = EnvironmentConfig.claudeApiKey;
    if (claudeKey.isNotEmpty) {
      backends.add(ClaudeBackend(apiKey: claudeKey));
    }

    _aiRouter = AIRouter(backends: backends);
    _aiEnabled =
        openaiKey.isNotEmpty || geminiKey.isNotEmpty || claudeKey.isNotEmpty;
    // ignore: unawaited_futures
    _analytics.logEvent(
      eventName: AnalyticsEvents.studySessionViewOpened,
      parameters: {
        'session_id': widget.sessionId,
        'subject': widget.subject,
        'topic': widget.topic,
      },
    );
    // Initialize audio service lazily
    // ignore: unawaited_futures
    _audio.initialize();

    // Load queue progress
    _loadQueueProgress();

    // Initialize lesson progress tracking
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeLessonProgress();
      // Load flashcards for this session
      _loadFlashcardsForSession();
    });
  }

  /// Load flashcards for the current study session
  Future<void> _loadFlashcardsForSession() async {
    final authProvider = context.read<AuthProvider>();
    final studyProvider = context.read<StudyProvider>();

    final userId = authProvider.user?.id;
    if (userId == null) {
      Logger.warning('Cannot load flashcards: no user logged in');
      return;
    }

    // Use the correct subjectId (courseId) to load flashcards
    await studyProvider.loadFlashcardsForSession(
      userId: userId,
      subjectId: widget.subjectId, // Use the actual subject/course ID
      topic: widget.topic,
    );
  }

  @override
  void dispose() {
    // ✅ Return to online presence status
    final userId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      UserPresenceService().setOnline(userId);
      Logger.info('Set presence back to online');
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // GradientScaffold handles gradient via provider internally

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          '${widget.subject} - ${widget.topic}',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: _showExitDialog,
        ),
        actions: [
          IconButton(
            tooltip: 'Bookmarks',
            icon: const Icon(Icons.bookmarks_outlined, color: Colors.white),
            onPressed: _showBookmarksDrawer,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            onPressed: _showHelpDialog,
          ),
          const SizedBox(width: 4),
          // Quick TTS controls
          IconButton(
            tooltip: 'Read Question',
            icon: const Icon(Icons.volume_up, color: Colors.white),
            onPressed: () async {
              final provider = context.read<StudyProvider>();
              if (provider.currentFlashcards.isEmpty) return;
              final idx = (_currentIndex - 1).clamp(
                0,
                provider.currentFlashcards.length - 1,
              );
              final card = provider.currentFlashcards[idx];
              await _audio.speakText(text: card.question);
              // ignore: unawaited_futures
              _analytics.logEvent(
                eventName: AnalyticsEvents.ttsQuestionSpoken,
                parameters: {
                  'session_id': widget.sessionId,
                  'index': _currentIndex,
                },
              );
            },
          ),
          IconButton(
            tooltip: 'Read Answer',
            icon: const Icon(Icons.record_voice_over, color: Colors.white),
            onPressed: () async {
              final provider = context.read<StudyProvider>();
              if (provider.currentFlashcards.isEmpty) return;
              final idx = (_currentIndex - 1).clamp(
                0,
                provider.currentFlashcards.length - 1,
              );
              final card = provider.currentFlashcards[idx];
              await _audio.speakText(text: card.answer);
              // ignore: unawaited_futures
              _analytics.logEvent(
                eventName: AnalyticsEvents.ttsAnswerSpoken,
                parameters: {
                  'session_id': widget.sessionId,
                  'index': _currentIndex,
                },
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Main content
          Consumer<StudyProvider>(
            builder: (context, studyProvider, child) {
              if (studyProvider.isLoading) {
                return _buildResponsiveContainer(
                  const GlassCard(
                    child: SizedBox(
                      height: 200,
                      child: Center(child: LoadingWidget()),
                    ),
                  ),
                );
              }

              if (studyProvider.currentFlashcards.isEmpty) {
                return _buildNoCardsState();
              }

              return _buildResponsiveContainer(
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.spacingM,
                      AppTheme.spacingS, // Reduced top padding
                      AppTheme.spacingM,
                      AppTheme.spacingM,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Lesson progress indicator (with reduced padding to prevent overflow)
                        const LessonProgressIndicator(),
                        const SizedBox(height: AppTheme.spacingS),
                        _buildSessionHeader(
                          total: studyProvider.currentFlashcards.length,
                        ),
                        const SizedBox(height: AppTheme.spacingS),
                        Expanded(
                          child: UniversalFlashcardDeck(
                            controller: _deckController,
                            questions: studyProvider.currentFlashcards
                                .map(
                                  (flashcard) => {
                                    'id': flashcard.id,
                                    // CONCEPT-TEST FORMAT: conceptNotes shown on front, question on back
                                    'question': flashcard.displayQuestion,
                                    'conceptNotes': flashcard.conceptNotes ??
                                        flashcard.displayFront,
                                    'concept': flashcard.concept ??
                                        flashcard.displayTitle,
                                    'example': flashcard.example,
                                    // Multiple choice options
                                    'options': flashcard.displayOptions,
                                    'correctAnswerIndex':
                                        flashcard.correctAnswerIndex ?? 0,
                                    'correctAnswer':
                                        flashcard.correctAnswerText,
                                    'explanation': flashcard.explanation,
                                    'hint': (flashcard.hints.isNotEmpty
                                        ? flashcard.hints.first
                                        : null),
                                    'difficulty': flashcard.difficulty,
                                    // Card type
                                    'type': flashcard.type,
                                    'isConceptTest': flashcard.isConceptTest,
                                    // DIAGRAM FIELDS - Imagen 3 generated images
                                    'diagramData': flashcard.diagramData,
                                    'diagramMimeType':
                                        flashcard.diagramMimeType,
                                    'diagramPrompt': flashcard.diagramPrompt,
                                    // Recycling metadata (if available)
                                    'timesReused':
                                        0, // Would come from Firestore
                                    'isVariation':
                                        false, // Would come from Firestore
                                    'variationNumber':
                                        1, // Would come from Firestore
                                  },
                                )
                                .toList(),
                            sessionId: widget.sessionId,
                            subject: widget.subject,
                            topic: widget.topic,
                            timePerQuestion:
                                null, // No time limit for study sessions
                            onAnswerSubmitted: (answer, questionIndex) {
                              final flashcard = studyProvider
                                  .currentFlashcards[questionIndex];
                              _submitRating(
                                _mapRatingAnswer(answer),
                                flashcardId: flashcard.id,
                              );
                              // ignore: unawaited_futures
                              _analytics.logEvent(
                                eventName: AnalyticsEvents.studyAnswerSubmitted,
                                parameters: {
                                  'session_id': widget.sessionId,
                                  'question_index': questionIndex + 1,
                                },
                              );
                            },
                            onDeckCompleted: () async {
                              // ignore: unawaited_futures
                              _analytics.logEvent(
                                eventName: AnalyticsEvents.studyDeckCompleted,
                                parameters: {
                                  'session_id': widget.sessionId,
                                  'total_cards':
                                      studyProvider.currentFlashcards.length,
                                },
                              );
                              await _completeSession();
                            },
                            showExplanations:
                                true, // Show explanations in study mode
                            allowFlip: true, // Allow flipping in study mode
                            mode: 'study',
                            autoAdvance: true, // Auto-advance in study mode
                            onQuestionChanged: (i) {
                              if (mounted) setState(() => _currentIndex = i);
                              // ignore: unawaited_futures
                              _analytics.logEvent(
                                eventName:
                                    AnalyticsEvents.flashcardQuestionChanged,
                                parameters: {
                                  'context': 'study',
                                  'session_id': widget.sessionId,
                                  'question_index': i,
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingM),
                        _buildSmartToolbar(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // XP Gain Animation Overlay
          if (_showingXpGain)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.3,
              left: 0,
              right: 0,
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 500),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: 0.5 + (value * 0.5),
                      child: Opacity(
                        opacity: value,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.successColor,
                                AppTheme.successColor.withValues(alpha: 0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(50),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.successColor.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.stars,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '+$_xpGained XP',
                                style: ResponsiveTypography.headline2(context)
                                    .copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSmartToolbar() {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: AppTheme.spacingS,
        children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.tips_and_updates),
            label: const Text('AI Explain'),
            onPressed: _aiEnabled ? _showAIExplain : null,
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.psychology_alt),
            label: const Text('AI Mnemonic'),
            onPressed: _aiEnabled ? _showAIMnemonic : null,
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Bookmark'),
            onPressed: _bookmarkCurrent,
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.bookmark_remove_outlined),
            label: const Text('Unbookmark'),
            onPressed: _unbookmarkCurrent,
          ),
        ],
      ),
    );
  }

  Future<void> _showAIExplain() async {
    if (!_aiEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI is not configured for this build')),
      );
      return;
    }
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;
    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];
    final result = await _aiRouter.chat({
      'task': 'tutoring',
      'messages': [
        {
          'role': 'system',
          'content': 'You are a patient tutor. Explain concisely and clearly.',
        },
        {
          'role': 'user',
          'content': 'Explain: ${card.question}. Answer: ${card.answer}',
        },
      ],
    });
    final content = result.isSuccess
        ? (result.data!['choices']?[0]?['message']?['content'] ?? 'No response')
        : (result.errorMessage ?? 'AI error');
    _showGlassBottomSheet('AI Explanation', content.toString());
    // ignore: unawaited_futures
    _analytics.logEvent(
      eventName: AnalyticsEvents.aiExplainRequested,
      parameters: {'session_id': widget.sessionId, 'index': _currentIndex},
    );
  }

  Future<void> _showAIMnemonic() async {
    if (!_aiEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI is not configured for this build')),
      );
      return;
    }
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;
    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];
    final result = await _aiRouter.chat({
      'task': 'creative',
      'messages': [
        {
          'role': 'system',
          'content': 'Create a short, memorable mnemonic for the concept.',
        },
        {
          'role': 'user',
          'content':
              'Make a mnemonic for: ${card.question}. Correct answer: ${card.answer}',
        },
      ],
    });
    final content = result.isSuccess
        ? (result.data!['choices']?[0]?['message']?['content'] ?? 'No response')
        : (result.errorMessage ?? 'AI error');
    _showGlassBottomSheet('AI Mnemonic', content.toString());
    // ignore: unawaited_futures
    _analytics.logEvent(
      eventName: AnalyticsEvents.aiMnemonicRequested,
      parameters: {'session_id': widget.sessionId, 'index': _currentIndex},
    );
  }

  Future<void> _bookmarkCurrent() async {
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;
    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];

    // optimistic UI
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Bookmarking card...')));

    // Resolve current user
    final auth = context.read<AuthProvider>();
    final userId = auth.user?.id;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be signed in to bookmark')),
      );
      return;
    }

    final res = await provider.bookmarkFlashcard(
      userId: userId,
      sessionId: widget.sessionId,
      flashcardId: card.id,
      subject: widget.subject,
      topic: widget.topic,
    );

    if (res.isSuccess) {
      // ignore: unawaited_futures
      _analytics.logEvent(
        eventName: AnalyticsEvents.flashcardBookmarked,
        parameters: {
          'session_id': widget.sessionId,
          'flashcard_id': card.id,
          'subject': widget.subject,
          'topic': widget.topic,
        },
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Bookmarked current card')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage ?? 'Bookmark failed')),
      );
    }
  }

  Future<void> _unbookmarkCurrent() async {
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;
    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];

    final auth = context.read<AuthProvider>();
    final userId = auth.user?.id;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('You must be signed in')));
      return;
    }

    final res = await provider.unbookmarkFlashcard(
      userId: userId,
      sessionId: widget.sessionId,
      flashcardId: card.id,
    );

    if (res.isSuccess) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed bookmark')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage ?? 'Unbookmark failed')),
      );
    }
  }

  void _showGlassBottomSheet(String title, String content) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ResponsiveTypography.headline2(context)),
                const SizedBox(height: AppTheme.spacingM),
                Text(content, style: ResponsiveTypography.body1(context)),
                const SizedBox(height: AppTheme.spacingM),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showBookmarksDrawer() async {
    final provider = context.read<StudyProvider>();
    final auth = context.read<AuthProvider>();
    final userId = auth.user?.id;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to view bookmarks')),
      );
      return;
    }

    final res = await provider.listBookmarks(
      userId: userId,
      sessionId: widget.sessionId,
    );
    if (!mounted) return;
    if (res.isError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage ?? 'Failed to load bookmarks')),
      );
      return;
    }

    final items = res.data ?? const <Map<String, dynamic>>[];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 500),
              child: items.isEmpty
                  ? Text(
                      'No bookmarks for this session',
                      style: ResponsiveTypography.body1(context),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final b = items[index];
                        return ListTile(
                          leading: const Icon(
                            Icons.bookmark,
                            color: AppTheme.primaryColor,
                          ),
                          title: Text(b['flashcardId'] ?? 'Unknown card'),
                          subtitle: Text(
                            '${b['subject'] ?? ''} • ${b['topic'] ?? ''}',
                          ),
                          trailing: Text(
                            (b['updatedAt'] is Timestamp)
                                ? (b['updatedAt'] as Timestamp)
                                    .toDate()
                                    .toLocal()
                                    .toString()
                                : '',
                            style: ResponsiveTypography.label2(context),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            final fid = (b['flashcardId'] ?? '').toString();
                            if (fid.isNotEmpty) {
                              final jumped = _deckController.jumpToId(fid);
                              if (!jumped) {
                                // Fallback: try mapping by index if stored
                                final idxRaw = b['index'];
                                if (idxRaw != null) {
                                  final idx = int.tryParse(idxRaw.toString());
                                  if (idx != null) {
                                    _deckController.jumpToIndex(idx);
                                  }
                                }
                              }
                            }
                          },
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSessionHeader({required int total}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Queue progress indicator (if available)
        if (_totalQueueCards > 0 && !_loadingQueue)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.queue_play_next,
                  size: 18,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  'Today\'s Queue: $_answeredCount/$_totalQueueCards cards',
                  style: ResponsiveTypography.label1(context).copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  height: 6,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: _answeredCount / _totalQueueCards,
                      backgroundColor: AppTheme.primaryColor.withValues(
                        alpha: 0.2,
                      ),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Original session info chips
        Wrap(
          spacing: AppTheme.spacingS,
          runSpacing: AppTheme.spacingS,
          children: [
            Chip(
              avatar: const Icon(Icons.book, size: 18),
              label: Text(
                widget.subject,
                style: ResponsiveTypography.label1(context),
              ),
            ),
            Chip(
              avatar: const Icon(Icons.topic, size: 18),
              label: Text(
                widget.topic,
                style: ResponsiveTypography.label1(context),
              ),
            ),
            Chip(
              avatar: const Icon(Icons.layers, size: 18),
              label: Text(
                '$total cards',
                style: ResponsiveTypography.label1(context),
              ),
            ),
            Chip(
              avatar: const Icon(Icons.timeline, size: 18),
              label: Text(
                '$_currentIndex / $total',
                style: ResponsiveTypography.label1(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResponsiveContainer(Widget child) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: child,
        ),
      ),
    );
  }

  Widget _buildNoCardsState() {
    return _buildResponsiveContainer(
      GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.school_outlined,
                size: 64,
                color: AppTheme.textTertiary,
              ),
              const SizedBox(height: AppTheme.spacingL),
              Text(
                'No Flashcards Available',
                style: ResponsiveTypography.headline2(context).copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingM),
              Text(
                'There are no flashcards available for this session. Please try again later.',
                style: ResponsiveTypography.body1(
                  context,
                ).copyWith(color: AppTheme.textTertiary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingXL),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Initialize lesson progress tracking
  void _initializeLessonProgress() {
    final studyProvider = context.read<StudyProvider>();
    final progressProvider = context.read<LessonProgressProvider>();

    if (studyProvider.currentFlashcards.isEmpty) return;

    // Start tracking with session ID as lesson ID
    progressProvider.startLesson(
      lessonId: widget.sessionId,
      totalFlashcards: studyProvider.currentFlashcards.length,
    );
  }

  /// Update progress after answering a flashcard
  void _updateLessonProgress(String rating) {
    final progressProvider = context.read<LessonProgressProvider>();

    // Consider 'easy' and 'good' as correct, others as incorrect
    final isCorrect = rating == 'easy' || rating == 'good';

    progressProvider.updateProgress(isCorrect: isCorrect);
  }

  /// Complete lesson and show celebration dialog if eligible
  Future<void> _completeLessonIfEligible() async {
    final progressProvider = context.read<LessonProgressProvider>();
    final authProvider = context.read<AuthProvider>();

    if (!progressProvider.canCompleteLesson) return;

    final userId = authProvider.user?.id;
    if (userId == null) return;

    // Complete the lesson
    final result = await progressProvider.completeLesson(
      userId: userId,
      timetableId: 'default', // You may want to pass actual timetable ID
      studyTimeMinutes: 30, // Calculate actual time or pass from session
    );

    if (result.isSuccess && mounted) {
      // Show completion dialog
      _showCompletionDialog(result.data!);
    }
  }

  /// Show lesson completion celebration dialog
  void _showCompletionDialog(dynamic completionResult) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LessonCompletionDialog(
        comprehensionScore: completionResult.comprehensionScore,
        flashcardsCompleted: completionResult.flashcardsCompleted,
        flashcardAccuracy: completionResult.flashcardAccuracy,
        onContinue: () {
          Navigator.of(context).pop();
          context.read<LessonProgressProvider>().clearCompletionResult();
        },
      ),
    );
  }

  void _submitRating(String rating, {required String flashcardId}) {
    setState(() {
      _ratings[flashcardId] = rating;
    });

    // Update lesson progress
    _updateLessonProgress(rating);

    // Haptic feedback based on rating
    final haptics = HapticFeedbackService();
    final sounds = SoundService();

    if (rating == 'easy' || rating == 'good') {
      haptics.correctAnswer();
      sounds.playCorrectAnswer();
      _showXpGainAnimation(10);
      // Reset wrong answer counter on correct
      _consecutiveWrongAnswers = 0;
    } else if (rating == 'hard' || rating == 'again') {
      haptics.wrongAnswer();
      sounds.playIncorrectAnswer();

      // 🎯 PROACTIVE AI HELP - Track consecutive wrong answers
      _consecutiveWrongAnswers++;

      // Offer AI help after threshold wrong answers
      if (_consecutiveWrongAnswers >= _wrongAnswerThreshold &&
          !_showingAIHelpOffer) {
        _offerProactiveAIHelp();
      }
    }

    // Check if lesson can be completed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _completeLessonIfEligible();
    });
  }

  /// 🎯 PROACTIVE AI HELP - Offer help when user is struggling
  void _offerProactiveAIHelp() {
    setState(() => _showingAIHelpOffer = true);

    // Play suggestion sound
    SoundService().playAISuggestion();
    HapticFeedbackService().notification();

    // Show in-app notification
    InAppNotificationOverlay().showInfo(
      context,
      title: '🤖 Need help?',
      message: 'I noticed you\'re struggling. Tap for AI explanation!',
      duration: const Duration(seconds: 5),
      onTap: () => _navigateToAITutorWithContext(),
    );
  }

  /// Navigate to AI Tutor with current card context
  void _navigateToAITutorWithContext() {
    final studyProvider = context.read<StudyProvider>();
    if (studyProvider.currentFlashcards.isEmpty) return;

    final idx = (_currentIndex - 1)
        .clamp(0, studyProvider.currentFlashcards.length - 1);
    final card = studyProvider.currentFlashcards[idx];

    // Navigate to AI tutor with the question pre-filled
    Navigator.of(context).pushNamed(
      '/ai-tutor',
      arguments: {
        'prefilledQuestion':
            'Help me understand this: ${card.question}\n\nThe answer is: ${card.answer}\n\nI\'m having trouble understanding this concept. Can you explain it in a simpler way?',
        'subject': widget.subject,
        'topic': widget.topic,
      },
    );

    setState(() {
      _showingAIHelpOffer = false;
      _consecutiveWrongAnswers = 0;
    });
  }

  /// Load today's queue progress
  Future<void> _loadQueueProgress() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    setState(() {
      _loadingQueue = true;
    });

    try {
      final queue = await _queueService.getCurrentQueue(userId);
      final answered = queue
          .where(
            (item) =>
                item.lockStatus == FlashcardLockStatus.answered &&
                item.wasCorrect == true,
          )
          .length;

      setState(() {
        _answeredCount = answered;
        _totalQueueCards = queue.length;
        _loadingQueue = false;
      });
    } catch (e) {
      setState(() {
        _loadingQueue = false;
      });
    }
  }

  /// Show XP gain animation
  void _showXpGainAnimation(int xp) {
    setState(() {
      _showingXpGain = true;
      _xpGained = xp;
    });

    // Hide animation after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showingXpGain = false;
        });
      }
    });
  }

  Future<void> _completeSession() async {
    if (_ratings.length <
        context.read<StudyProvider>().currentFlashcards.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please rate all flashcards before completing the session',
          ),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    // submitting state not tracked in this simplified flow

    final studyProvider = context.read<StudyProvider>();
    final result = await studyProvider.completeStudySession(
      sessionId: widget.sessionId,
      ratings: _ratings,
    );

    if (result.isSuccess && mounted) {
      final masteryScore = result.data!['masteryScore'] as double? ?? 0.0;
      final masteryPercentage = (masteryScore * 100).toStringAsFixed(0);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Session completed! Score: $masteryPercentage%'),
          backgroundColor: AppTheme.successColor,
        ),
      );

      // Check if mastery is high enough to suggest marketplace publishing
      if (masteryScore >= 0.80) {
        await _showMarketplaceSuggestion(masteryScore);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Failed to complete session'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }

    // submitting state not tracked in this simplified flow
  }

  /// Show dialog suggesting marketplace publishing for mastered deck
  Future<void> _showMarketplaceSuggestion(double masteryScore) async {
    final studyProvider = context.read<StudyProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    final flashcards = studyProvider.currentFlashcards;
    if (flashcards.isEmpty) return;

    final masteryPercentage = (masteryScore * 100).toInt();
    final deckTitle = '${widget.subject}: ${widget.topic}';

    if (!mounted) return;

    final shouldPublish = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.emoji_events,
                color: AppTheme.successColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Deck Mastered!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎉 Congratulations! You achieved $masteryPercentage% mastery!',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.successColor.withValues(alpha: 0.1),
                    AppTheme.primaryColor.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.successColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.store,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Publish Mastered Deck to Marketplace',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Share your mastered study deck\n'
                    '• Include your $masteryPercentage% mastery as quality proof\n'
                    '• Earn Learning Points (LP) from sales\n'
                    '• Help others master this topic\n'
                    '• Build your expert profile',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Would you like to publish "$deckTitle" to the marketplace?',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Maybe Later',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.publish),
            label: const Text('Publish Mastered Deck'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldPublish == true && mounted) {
      // Convert session flashcards to SRS flashcards for marketplace
      final srsFlashcards = flashcards
          .map(
            (card) => srs_model.Flashcard(
              id: card.id,
              userId: userId,
              subjectId: '', // Will be filled by marketplace service
              documentId: '',
              deckId: '',
              front: card.question,
              back: card.answer,
              topic: widget.topic,
              tags: card.tags,
              difficulty: _mapDifficultyToInt(card.difficulty),
              createdAt: DateTime.now(),
              nextReviewDate: DateTime.now().add(const Duration(days: 1)),
              reviewCount: 0,
              easeFactor: 2.5,
              lastRating: srs_model.CardRating.good,
              interval: 1,
              repetition: 0,
              totalReviews: 0,
              correctReviews: 0,
              consecutiveCorrect: 0,
            ),
          )
          .toList();

      // Navigate to PublishScreen with pre-filled deck data
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PublishScreen(
            userId: userId,
            initialDeckCards: srsFlashcards,
            initialTitle: deckTitle,
            initialSubject: widget.subject,
            initialDescription:
                'Mastered study deck with $masteryPercentage% proficiency. '
                'Covers ${widget.topic} with ${flashcards.length} flashcards. '
                'Proven effective through personal study session.',
          ),
        ),
      );
    }
  }

  /// Map difficulty string to integer (1-5)
  int _mapDifficultyToInt(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return 2;
      case 'medium':
        return 3;
      case 'hard':
        return 4;
      default:
        return 3;
    }
  }

  String _mapRatingAnswer(String answer) {
    switch (answer) {
      case 'Again':
        return 'again';
      case 'Hard':
        return 'hard';
      case 'Good':
        return 'good';
      case 'Easy':
        return 'easy';
      default:
        return 'good';
    }
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Exit Study Session',
          style: ResponsiveTypography.headline2(context),
        ),
        content: Text(
          'Are you sure you want to exit? Your progress will be saved.',
          style: ResponsiveTypography.body1(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Continue Studying',
              style: ResponsiveTypography.label1(context),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'Exit',
              style: ResponsiveTypography.label1(
                context,
              ).copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Study Session Help',
          style: ResponsiveTypography.headline2(context),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• Tap "Show Answer" to reveal the answer',
              style: ResponsiveTypography.body1(context),
            ),
            const SizedBox(height: 8),
            Text(
              '• Rate your confidence after seeing the answer',
              style: ResponsiveTypography.body1(context),
            ),
            const SizedBox(height: 8),
            Text(
              '• Use Previous/Next to navigate between cards',
              style: ResponsiveTypography.body1(context),
            ),
            const SizedBox(height: 8),
            Text(
              '• Complete the session when you\'re done',
              style: ResponsiveTypography.body1(context),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Got it', style: ResponsiveTypography.label1(context)),
          ),
        ],
      ),
    );
  }
}
