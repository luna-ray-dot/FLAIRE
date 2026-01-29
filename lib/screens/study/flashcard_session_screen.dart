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

// Revolutionary Learning Services
import '../../services/multi_modal_review_service.dart';
import '../../services/knowledge_graph_service.dart';

// 🎯 Emotion types for adaptive difficulty tracking
enum UserEmotion {
  confident, // 😊 - Felt easy, knew the answer
  unsure, // 😐 - Uncertain, needed to think
  confused, // 😰 - Didn't understand, need help
  frustrated, // 😡 - Struggling, feeling stuck
  neutral, // Default if no emotion selected
}

// 🎯 Emotional states detected by adaptive difficulty system
enum EmotionalState {
  confident, // High accuracy, fast answers
  focused, // Good pace, steady progress
  struggling, // Low accuracy, long times
  frustrated, // Low accuracy, rushing
  fatigued, // Declining performance
  bored, // Too easy, very fast
}

// 🎯 Helper to convert user emotion to parameters
Map<String, dynamic> emotionToData(UserEmotion emotion) {
  return {
    'emotion': emotion.name,
    'timestamp': DateTime.now().toIso8601String(),
  };
}

/// Flashcard Session Screen for studying with flashcards
class FlashcardSessionScreen extends StatefulWidget {
  const FlashcardSessionScreen({
    super.key,
    required this.sessionId,
    required this.subjectId,
    required this.subject,
    this.topic, // Made optional - null means load all flashcards for the course
  });
  final String sessionId;
  final String subjectId; // The actual subject/course ID for loading flashcards
  final String subject; // The display name of the subject
  final String? topic; // Made optional - null means no topic filtering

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

  // Revolutionary Learning Services
  // Only keep services that are currently used in this screen. Remove
  // unused services to satisfy analyzer until full feature plumbing is
  // implemented.
  final MultiModalReviewService _multiModalService = MultiModalReviewService();
  final KnowledgeGraphService _knowledgeGraphService = KnowledgeGraphService();

  // Queue state
  int _answeredCount = 0;
  int _totalQueueCards = 0;
  bool _loadingQueue = false;

  // XP animation state
  bool _showingXpGain = false;
  int _xpGained = 0;

  // 🎯 Active Recall State (kept fields that are actively used)
  int _currentHintLevel = 0; // 0 = no hint shown, 1-3 = hint levels
  List<String> _progressiveHints = [];

  // 🎯 Gamification State (only XP is used in the UI today)
  int _sessionXP = 0;

  // 🎯 PROACTIVE AI HELP SYSTEM - A+ Enhancement
  int _consecutiveWrongAnswers = 0;
  bool _showingAIHelpOffer = false;
  static const int _wrongAnswerThreshold = 2; // Offer help after 2 wrong

  // 🎯 Phase 2: Interleaved Practice & Adaptive Difficulty
  bool _interleavedPracticeEnabled = false;
  String _currentDifficultyLevel = 'medium'; // easy/medium/hard
  int _recentCorrectAnswers = 0;
  int _recentAttempts = 0;

  // 🎯 Phase 2B-3: Active Recall Prompts
  int _cardsSinceLastRecall = 0;
  static const int _recallPromptInterval = 10; // Show recall every 10 cards
  List<String> _recentCardTopics = []; // Track recent topics for recall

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

    // OpenAI GPT-4o backend (ClaudeBackend uses OpenAI API)
    final claudeKey = EnvironmentConfig.openAIApiKey;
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

    print('🔍 Loading flashcards for course: ${widget.subjectId}');

    // Use the correct subjectId (courseId) to load flashcards
    await studyProvider.loadFlashcardsForSession(
      userId: userId,
      subjectId: widget.subjectId, // This is actually the courseId now
      courseId: widget.subjectId, // Pass courseId explicitly for filtering
      topic: widget.topic,
    );

    print('✅ Loaded ${studyProvider.currentFlashcards.length} flashcards');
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
          widget.topic != null
              ? '${widget.subject} - ${widget.topic}'
              : widget.subject, // Show only subject name when no specific topic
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
          // 🎯 NEW: Session XP Display
          if (_sessionXP > 0)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.withValues(alpha: 0.3),
                    Colors.amber.withValues(alpha: 0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.amber.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.stars, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$_sessionXP XP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          // Quick TTS control - Read current content aloud
          IconButton(
            tooltip: 'Read Aloud',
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
          // Settings drawer with hints, interleaved practice, and more
          IconButton(
            tooltip: 'Study Tools',
            icon: const Icon(Icons.tune, color: Colors.white),
            onPressed: _showStudyToolsDrawer,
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

                        // 🎯 Phase 2: Interleaved Practice & Adaptive Difficulty
                        _buildRevolutionaryLearningControls(),
                        const SizedBox(height: AppTheme.spacingS),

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
          // 🎯 NEW: Progressive Hints Button
          ElevatedButton.icon(
            icon: const Icon(Icons.lightbulb_outline),
            label: Text(_currentHintLevel == 0
                ? 'Need Hint?'
                : 'Hint ${_currentHintLevel}/3'),
            onPressed: _currentHintLevel < 3 ? _showNextHint : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.withValues(alpha: 0.2),
              foregroundColor: Colors.amber,
            ),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.tips_and_updates),
            label: const Text('AI Explain'),
            onPressed: _aiEnabled ? _showAIExplain : null,
          ),
        ],
      ),
    );
  }

  /// Study Tools Drawer - contains hints, interleaved practice, bookmarks, help
  void _showStudyToolsDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.grey.shade900,
                Colors.black,
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade600,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              const Text(
                'Study Tools',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // Progressive Hints
              ListTile(
                leading:
                    const Icon(Icons.lightbulb_outline, color: Colors.amber),
                title: Text(
                  _currentHintLevel == 0
                      ? 'Need a Hint?'
                      : 'Hint Level ${_currentHintLevel}/3',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Get progressive hints to help you remember',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: _currentHintLevel < 3
                    ? () {
                        Navigator.pop(context);
                        _showNextHint();
                      }
                    : null,
                trailing: _currentHintLevel < 3
                    ? const Icon(Icons.chevron_right, color: Colors.white54)
                    : const Icon(Icons.check, color: Colors.green),
              ),

              const Divider(color: Colors.white24),

              // AI Explain
              ListTile(
                leading: const Icon(Icons.tips_and_updates, color: Colors.blue),
                title: const Text(
                  'AI Explain',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Get AI-powered explanation for this concept',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: _aiEnabled
                    ? () {
                        Navigator.pop(context);
                        _showAIExplain();
                      }
                    : null,
                trailing:
                    const Icon(Icons.chevron_right, color: Colors.white54),
              ),

              const Divider(color: Colors.white24),

              // Read Answer Aloud (TTS)
              ListTile(
                leading:
                    const Icon(Icons.record_voice_over, color: Colors.purple),
                title: const Text(
                  'Read Answer',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Listen to the answer read aloud',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final provider = context.read<StudyProvider>();
                  if (provider.currentFlashcards.isEmpty) return;
                  final idx = (_currentIndex - 1).clamp(
                    0,
                    provider.currentFlashcards.length - 1,
                  );
                  final card = provider.currentFlashcards[idx];
                  await _audio.speakText(text: card.answer);
                },
                trailing:
                    const Icon(Icons.chevron_right, color: Colors.white54),
              ),

              const Divider(color: Colors.white24),

              // Interleaved Practice Toggle
              StatefulBuilder(
                builder: (context, setModalState) {
                  return ListTile(
                    leading: Icon(
                      Icons.shuffle,
                      color: _interleavedPracticeEnabled
                          ? Colors.green
                          : Colors.grey,
                    ),
                    title: const Text(
                      'Interleaved Practice',
                      style: TextStyle(color: Colors.white),
                    ),
                    subtitle: const Text(
                      'Mix topics for better long-term retention',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    trailing: Switch(
                      value: _interleavedPracticeEnabled,
                      onChanged: (value) {
                        setModalState(() {});
                        setState(() {
                          _interleavedPracticeEnabled = value;
                        });
                      },
                      activeColor: Colors.green,
                    ),
                  );
                },
              ),

              const Divider(color: Colors.white24),

              // Bookmarks
              ListTile(
                leading:
                    const Icon(Icons.bookmarks_outlined, color: Colors.orange),
                title: const Text(
                  'Bookmarks',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'View saved flashcards',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showBookmarksDrawer();
                },
                trailing:
                    const Icon(Icons.chevron_right, color: Colors.white54),
              ),

              const Divider(color: Colors.white24),

              // Help
              ListTile(
                leading: const Icon(Icons.help_outline, color: Colors.teal),
                title: const Text(
                  'Help & Tips',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Learn how to use flashcard features',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showHelpDialog();
                },
                trailing:
                    const Icon(Icons.chevron_right, color: Colors.white54),
              ),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  /// 🎯 Phase 2: Revolutionary Learning Controls
  /// Interleaved Practice Toggle + Adaptive Difficulty Indicator
  Widget _buildRevolutionaryLearningControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.withValues(alpha: 0.2),
            Colors.indigo.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Adaptive Difficulty Indicator
          Expanded(
            flex: 2,
            child: _buildDifficultyIndicator(),
          ),
          const SizedBox(width: 12),
          // Interleaved Practice Toggle
          Expanded(
            flex: 3,
            child: _buildInterleavedPracticeToggle(),
          ),
        ],
      ),
    );
  }

  /// Adaptive Difficulty Level Indicator
  Widget _buildDifficultyIndicator() {
    Color difficultyColor;
    IconData difficultyIcon;
    String difficultyText;

    switch (_currentDifficultyLevel) {
      case 'easy':
        difficultyColor = Colors.green;
        difficultyIcon = Icons.trending_down;
        difficultyText = 'Easy';
        break;
      case 'hard':
        difficultyColor = Colors.red;
        difficultyIcon = Icons.trending_up;
        difficultyText = 'Hard';
        break;
      case 'medium':
      default:
        difficultyColor = Colors.orange;
        difficultyIcon = Icons.trending_flat;
        difficultyText = 'Medium';
    }

    // Calculate accuracy for display
    final accuracy = _recentAttempts > 0
        ? (_recentCorrectAnswers / _recentAttempts * 100).round()
        : 0;

    return GestureDetector(
      onTap: () {
        // Show explanation of adaptive difficulty
        _showAdaptiveDifficultyInfo();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: difficultyColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: difficultyColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(difficultyIcon, color: difficultyColor, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    difficultyText,
                    style: TextStyle(
                      color: difficultyColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_recentAttempts > 0)
                    Text(
                      '$accuracy% recent',
                      style: TextStyle(
                        color: difficultyColor.withValues(alpha: 0.8),
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Interleaved Practice Toggle
  Widget _buildInterleavedPracticeToggle() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _interleavedPracticeEnabled = !_interleavedPracticeEnabled;
        });
        HapticFeedbackService().selectionClick();

        // Show feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _interleavedPracticeEnabled
                  ? '🔀 Interleaved Practice ON - Mixing topics for better retention!'
                  : '📚 Interleaved Practice OFF - Standard topic order',
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: _interleavedPracticeEnabled
                ? Colors.green.withValues(alpha: 0.9)
                : Colors.grey.withValues(alpha: 0.9),
          ),
        );

        // Analytics
        _analytics.logEvent(
          eventName: 'interleaved_practice_toggled',
          parameters: {
            'enabled': _interleavedPracticeEnabled,
            'session_id': widget.sessionId,
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _interleavedPracticeEnabled
              ? Colors.purple.withValues(alpha: 0.2)
              : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _interleavedPracticeEnabled
                ? Colors.purple.withValues(alpha: 0.4)
                : Colors.grey.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _interleavedPracticeEnabled ? Icons.shuffle : Icons.list,
              color: _interleavedPracticeEnabled
                  ? Colors.purple.shade300
                  : Colors.grey.shade400,
              size: 16,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _interleavedPracticeEnabled
                    ? 'Interleaved Practice ON'
                    : 'Interleaved Practice OFF',
                style: TextStyle(
                  color: _interleavedPracticeEnabled
                      ? Colors.purple.shade200
                      : Colors.grey.shade300,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Show info dialog about adaptive difficulty
  void _showAdaptiveDifficultyInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_graph, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text('Adaptive Difficulty'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI automatically adjusts question difficulty based on your performance:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            _buildDifficultyInfoRow(
              Colors.green,
              Icons.trending_down,
              'Easy',
              'You\'re doing great! Questions are easier to build confidence.',
            ),
            const SizedBox(height: 8),
            _buildDifficultyInfoRow(
              Colors.orange,
              Icons.trending_flat,
              'Medium',
              'Balanced difficulty for optimal learning.',
            ),
            const SizedBox(height: 8),
            _buildDifficultyInfoRow(
              Colors.red,
              Icons.trending_up,
              'Hard',
              'Challenging questions to push your limits!',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: Colors.amber, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'System adjusts based on your recent accuracy to keep you in the optimal learning zone!',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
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

  Widget _buildDifficultyInfoRow(
    Color color,
    IconData icon,
    String level,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                level,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                description,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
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

  /// 🎯 Phase 2B: Multi-Modal Visual Aid
  /// Shows visual representation of current flashcard concept
  Future<void> _showVisualAid() async {
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;

    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Generating visual aid...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Extract key points from question and answer
      final keyPoints = [
        card.question,
        card.answer,
        if (card.explanation.isNotEmpty) card.explanation,
      ];

      // Generate visual aid
      final visualAid = await _multiModalService.generateVisualAid(
        topicId: card.id,
        topicTitle: card.question,
        type: VisualAidType.mindMap,
        keyPoints: keyPoints,
      );

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show visual aid dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.image, color: Colors.purple),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    visualAid.title,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description
                  Text(
                    visualAid.description,
                    style: const TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Visual aid type badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.purple.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getVisualAidIcon(visualAid.type),
                          color: Colors.purple,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          visualAid.type.toString().split('.').last,
                          style: const TextStyle(
                            color: Colors.purple,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Placeholder image (in production would show real image)
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _getVisualAidIcon(visualAid.type),
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Visual Aid Preview',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '(Generated in production)',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Key elements
                  const Text(
                    'Key Elements:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...visualAid.keyElements.map(
                    (element) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ',
                              style: TextStyle(color: Colors.purple)),
                          Expanded(
                            child: Text(
                              element,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Interaction hints
                  if (visualAid.interactionHints.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.lightbulb_outline,
                                  color: Colors.amber, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Study Tips:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...visualAid.interactionHints.map(
                            (hint) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $hint',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }

      // Analytics
      _analytics.logEvent(
        eventName: 'visual_aid_viewed',
        parameters: {
          'session_id': widget.sessionId,
          'card_id': card.id,
          'visual_type': visualAid.type.toString().split('.').last,
        },
      );
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate visual aid: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  IconData _getVisualAidIcon(VisualAidType type) {
    switch (type) {
      case VisualAidType.diagram:
        return Icons.account_tree;
      case VisualAidType.mindMap:
        return Icons.hub_outlined;
      case VisualAidType.flowchart:
        return Icons.alt_route;
      case VisualAidType.chart:
        return Icons.bar_chart;
    }
  }

  // ============================================================================
  // 🎯 PHASE 2B-2: KNOWLEDGE GRAPH VIEWER
  // ============================================================================

  /// Shows an interactive knowledge graph/concept map
  /// Research: Visual concept mapping improves understanding and retention
  /// - Shows relationships between topics
  /// - Identifies knowledge gaps
  /// - Better exam preparation
  Future<void> _showKnowledgeGraph() async {
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Building concept map...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Get current card info
      final idx = (_currentIndex - 1).clamp(
        0,
        provider.currentFlashcards.length - 1,
      );
      final card = provider.currentFlashcards[idx];

      // For demo purposes, create a sample concept graph
      // In production, this would fetch from KnowledgeGraphService
      final concepts = _knowledgeGraphService.getAllConcepts();

      // Add sample concepts if empty (for demo)
      if (concepts.isEmpty) {
        _addSampleConcepts(card.question);
      }

      // Get all concepts again
      final allConcepts = _knowledgeGraphService.getAllConcepts();

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show knowledge graph dialog
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (context) => _buildKnowledgeGraphDialog(allConcepts),
      );

      // Track analytics
      AnalyticsService().logEvent(
        eventName: 'knowledge_graph_viewed',
        parameters: {
          'card_id': card.id,
          'concept_count': allConcepts.length,
        },
      );
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load knowledge graph: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Adds sample concepts for demonstration
  void _addSampleConcepts(String topic) {
    // Extract main topic from question
    final mainTopic = topic.split(' ').take(3).join(' ');

    // Add main concept
    _knowledgeGraphService.addConcept(
      id: 'main',
      name: mainTopic,
      description: 'Main topic being studied',
      difficulty: ConceptDifficulty.intermediate,
      estimatedStudyHours: 2.0,
    );

    // Add related concepts
    _knowledgeGraphService.addConcept(
      id: 'prerequisite',
      name: 'Prerequisites',
      description: 'Foundation concepts needed',
      difficulty: ConceptDifficulty.beginner,
      estimatedStudyHours: 1.0,
    );

    _knowledgeGraphService.addConcept(
      id: 'advanced',
      name: 'Advanced Topics',
      description: 'Next level concepts',
      difficulty: ConceptDifficulty.advanced,
      estimatedStudyHours: 3.0,
    );

    _knowledgeGraphService.addConcept(
      id: 'related1',
      name: 'Related Concept A',
      description: 'Connected topic',
      difficulty: ConceptDifficulty.intermediate,
      estimatedStudyHours: 1.5,
    );

    _knowledgeGraphService.addConcept(
      id: 'related2',
      name: 'Related Concept B',
      description: 'Another connected topic',
      difficulty: ConceptDifficulty.intermediate,
      estimatedStudyHours: 1.5,
    );

    // Add relationships
    _knowledgeGraphService.addPrerequisite(
      conceptId: 'main',
      prerequisiteId: 'prerequisite',
    );

    _knowledgeGraphService.addPrerequisite(
      conceptId: 'advanced',
      prerequisiteId: 'main',
    );
  }

  /// Builds the knowledge graph dialog UI
  Widget _buildKnowledgeGraphDialog(List<ConceptNode> concepts) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.cyan.shade900.withValues(alpha: 0.95),
              Colors.blue.shade900.withValues(alpha: 0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.cyan.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.cyan.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_tree_outlined,
                      color: Colors.cyan,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Knowledge Graph',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Visual map of concept relationships',
                          style: TextStyle(
                            color: Colors.cyan.shade200,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.cyan, height: 1),

            // Graph visualization area
            Expanded(
              child: concepts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_tree_outlined,
                            size: 80,
                            color: Colors.cyan.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No concept graph available yet',
                            style: TextStyle(
                              color: Colors.cyan.shade200,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Study more to build your knowledge map!',
                            style: TextStyle(
                              color: Colors.cyan.shade300,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          // Info banner
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.cyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.cyan.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  color: Colors.cyan,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Tap concepts to see details • Arrows show learning paths',
                                    style: TextStyle(
                                      color: Colors.cyan.shade100,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Concept nodes
                          ...concepts.map((concept) => Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _buildConceptNode(concept),
                              )),
                        ],
                      ),
                    ),
            ),

            // Footer with legend
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                border: Border(
                  top: BorderSide(
                    color: Colors.cyan.withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildLegendItem(
                    Icons.circle,
                    'Beginner',
                    Colors.green,
                  ),
                  _buildLegendItem(
                    Icons.circle,
                    'Intermediate',
                    Colors.orange,
                  ),
                  _buildLegendItem(
                    Icons.circle,
                    'Advanced',
                    Colors.red,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a single concept node card
  Widget _buildConceptNode(ConceptNode concept) {
    Color difficultyColor;
    switch (concept.difficulty) {
      case ConceptDifficulty.beginner:
      case ConceptDifficulty.elementary:
        difficultyColor = Colors.green;
        break;
      case ConceptDifficulty.intermediate:
        difficultyColor = Colors.orange;
        break;
      case ConceptDifficulty.advanced:
      case ConceptDifficulty.expert:
        difficultyColor = Colors.red;
        break;
    }

    return InkWell(
      onTap: () => _showConceptDetails(concept),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: difficultyColor.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Difficulty indicator
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: difficultyColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                // Name
                Expanded(
                  child: Text(
                    concept.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Mastery badge
                if (concept.masteryLevel > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.cyan.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${(concept.masteryLevel * 100).toInt()}%',
                      style: const TextStyle(
                        color: Colors.cyan,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              concept.description,
              style: TextStyle(
                color: Colors.grey.shade300,
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 16,
                  color: Colors.cyan.shade300,
                ),
                const SizedBox(width: 4),
                Text(
                  '${concept.estimatedStudyHours.toStringAsFixed(1)}h',
                  style: TextStyle(
                    color: Colors.cyan.shade300,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.label_outline,
                  size: 16,
                  color: Colors.cyan.shade300,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    concept.tags.take(2).join(', '),
                    style: TextStyle(
                      color: Colors.cyan.shade300,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Shows detailed information about a concept
  void _showConceptDetails(ConceptNode concept) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.lightbulb_outline,
              color: Colors.cyan.shade300,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                concept.name,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              concept.description,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(
              Icons.bar_chart,
              'Difficulty',
              concept.difficulty.toString().split('.').last.toUpperCase(),
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              Icons.schedule,
              'Study Time',
              '${concept.estimatedStudyHours.toStringAsFixed(1)} hours',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              Icons.trending_up,
              'Mastery',
              '${(concept.masteryLevel * 100).toInt()}%',
            ),
            if (concept.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildDetailRow(
                Icons.label,
                'Tags',
                concept.tags.join(', '),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Builds a detail row for concept details dialog
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  /// Builds a legend item for the graph footer
  Widget _buildLegendItem(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade300,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // 🎯 PHASE 2B-3: ACTIVE RECALL PROMPTS
  // ============================================================================

  /// Tracks studied card and triggers recall prompts periodically
  /// Research: Retrieval practice improves retention by 50% (Karpicke & Blunt, 2011)
  void _trackCardForRecall() {
    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;

    final idx = (_currentIndex - 1).clamp(
      0,
      provider.currentFlashcards.length - 1,
    );
    final card = provider.currentFlashcards[idx];

    setState(() {
      _cardsSinceLastRecall++;

      // Store card topic for recall
      final topic = card.question.split(' ').take(5).join(' '); // First 5 words
      if (!_recentCardTopics.contains(topic)) {
        _recentCardTopics.add(topic);

        // Keep only last 15 topics
        if (_recentCardTopics.length > 15) {
          _recentCardTopics.removeAt(0);
        }
      }
    });

    // Show recall prompt every N cards
    if (_cardsSinceLastRecall >= _recallPromptInterval &&
        _recentCardTopics.length >= 3) {
      // Delay slightly so it doesn't interfere with rating
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _showActiveRecallPrompt();
        }
      });
    }
  }

  /// Shows an active recall challenge prompt
  Future<void> _showActiveRecallPrompt() async {
    // Reset counter
    setState(() {
      _cardsSinceLastRecall = 0;
    });

    // Play notification sound
    SoundService().playAISuggestion();
    HapticFeedbackService().notification();

    // Show recall challenge dialog
    if (!mounted) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => _buildRecallPromptDialog(),
    );

    // Track analytics
    if (result != null) {
      AnalyticsService().logEvent(
        eventName: 'active_recall_prompt',
        parameters: {
          'completed': result,
          'topics_count': _recentCardTopics.length,
        },
      );
    }
  }

  /// Builds the active recall prompt dialog
  Widget _buildRecallPromptDialog() {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade900.withValues(alpha: 0.95),
              Colors.purple.shade900.withValues(alpha: 0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.purple.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.psychology_alt_outlined,
                      color: Colors.purple,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🧠 Quick Recall!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Test your memory',
                          style: TextStyle(
                            color: Colors.purple,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.purple, height: 1),

            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Info box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.purple.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Retrieval practice strengthens memory by 50%',
                            style: TextStyle(
                              color: Colors.purple.shade100,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Challenge text
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          'Without looking back:',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Name 3 concepts you studied in the last few cards',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Recent topics hint (subtle)
                  Text(
                    'Hint: Think about the last ${_recentCardTopics.length} topics',
                    style: TextStyle(
                      color: Colors.purple.shade200,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.purple),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(color: Colors.purple),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context, true);
                        _showRecallAnswerDialog();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'I\'m Ready!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows dialog to enter recall answers
  void _showRecallAnswerDialog() {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit_outlined, color: Colors.purple),
            SizedBox(width: 12),
            Text('Your Answer'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'List 3 concepts you recall:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: '1. Concept A\n2. Concept B\n3. Concept C',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: Colors.purple),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Actually you studied: ${_recentCardTopics.take(3).join(", ")}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _showRecallFeedback(controller.text);
            },
            icon: const Icon(Icons.check),
            label: const Text('Submit'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
            ),
          ),
        ],
      ),
    );
  }

  /// Shows feedback after recall attempt
  void _showRecallFeedback(String answer) {
    final hasAnswer = answer.trim().isNotEmpty;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              hasAnswer ? Icons.psychology : Icons.lightbulb_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasAnswer
                    ? 'Great! Retrieval practice strengthens memory 🧠'
                    : 'Try again next time! Active recall gets easier with practice',
              ),
            ),
          ],
        ),
        backgroundColor: hasAnswer ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );

    // Play success sound
    if (hasAnswer) {
      SoundService().playCorrectAnswer();
      HapticFeedbackService().success();
    }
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
      topic: widget.topic ?? 'General Review', // Provide default if null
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
            if (widget.topic !=
                null) // Only show topic chip if topic is specified
              Chip(
                avatar: const Icon(Icons.topic, size: 18),
                label: Text(
                  widget.topic!,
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

    // Determine if answer was correct
    final bool isCorrect = (rating == 'easy' || rating == 'good');

    // 🎯 Phase 2: Track for Adaptive Difficulty
    setState(() {
      _recentAttempts++;
      if (isCorrect) {
        _recentCorrectAnswers++;
      }

      // Update difficulty based on last 10 attempts
      if (_recentAttempts >= 10) {
        final accuracy = _recentCorrectAnswers / _recentAttempts;
        if (accuracy >= 0.80) {
          _currentDifficultyLevel = 'hard';
        } else if (accuracy < 0.50) {
          _currentDifficultyLevel = 'easy';
        } else {
          _currentDifficultyLevel = 'medium';
        }

        // Reset counters for next window
        if (_recentAttempts >= 15) {
          _recentAttempts = 0;
          _recentCorrectAnswers = 0;
        }
      }
    });

    // 🎯 NEW: Show quick emotion picker (non-blocking)
    _showQuickEmotionPicker(flashcardId, isCorrect);

    // Haptic feedback based on rating
    final haptics = HapticFeedbackService();
    final sounds = SoundService();

    if (isCorrect) {
      haptics.correctAnswer();
      sounds.playCorrectAnswer();

      // 🎯 NEW: Calculate XP with bonus for no hints
      final baseXP = 10;
      final xpMultiplier =
          _currentHintLevel == 0 ? 1.5 : (_currentHintLevel == 1 ? 1.2 : 1.0);
      final earnedXP = (baseXP * xpMultiplier).round();

      _showXpGainAnimation(earnedXP);

      // 🎯 NEW: Update session XP
      setState(() {
        _sessionXP += earnedXP;
      });

      // Reset wrong answer counter on correct
      _consecutiveWrongAnswers = 0;

      // Reset hint state for next card
      setState(() {
        _currentHintLevel = 0;
        _progressiveHints = [];
      });

      // 🎯 Phase 2B-3: Track for Active Recall Prompts
      _trackCardForRecall();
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

      // 🎯 Phase 2B-3: Track for Active Recall Prompts
      _trackCardForRecall();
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
              topic:
                  widget.topic ?? 'General Review', // Provide default if null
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

  // 🎯 REVOLUTIONARY LEARNING FEATURES - Phase 1A

  /// Show progressive hint for current flashcard
  Future<void> _showNextHint() async {
    if (_currentHintLevel >= 3) return;

    final provider = context.read<StudyProvider>();
    if (provider.currentFlashcards.isEmpty) return;

    final idx =
        (_currentIndex - 1).clamp(0, provider.currentFlashcards.length - 1);
    final card = provider.currentFlashcards[idx];

    // Use existing hint if available
    String hint;
    if (card.hints.isNotEmpty && _currentHintLevel < card.hints.length) {
      hint = card.hints[_currentHintLevel];
    } else {
      // Generate generic hint based on level
      hint = _currentHintLevel == 0
          ? '💡 Think about the key concept and main idea...'
          : _currentHintLevel == 1
              ? '💡 Consider how this relates to what you\'ve learned...'
              : '💡 The answer is closely related to the question prompt...';
    }

    setState(() {
      _currentHintLevel++;
      _progressiveHints.add(hint);
    });

    // Show hint in snackbar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('💡 Hint ${_currentHintLevel}/3: $hint'),
          backgroundColor: Colors.amber.shade700,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: Colors.white,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
        ),
      );
    }

    // Track hint usage
    await _analytics.logEvent(
      eventName: 'hint_used',
      parameters: {
        'session_id': widget.sessionId,
        'card_id': card.id,
        'hint_level': _currentHintLevel,
        'subject': widget.subject,
        'topic': widget.topic,
      },
    );

    Logger.info('Hint shown: Level ${_currentHintLevel}/3 for card ${card.id}');
  }

  /// Show quick emotion picker dialog (auto-dismisses after 3 seconds)
  void _showQuickEmotionPicker(String flashcardId, bool wasCorrect) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.95),
                Colors.black.withValues(alpha: 0.85),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'How did you feel about this?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildQuickEmotionButton('😊', UserEmotion.confident),
                  _buildQuickEmotionButton('😐', UserEmotion.unsure),
                  _buildQuickEmotionButton('😰', UserEmotion.confused),
                  _buildQuickEmotionButton('😡', UserEmotion.frustrated),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Auto-closes in 3s',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Auto-dismiss after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  /// Build emotion button for quick picker
  Widget _buildQuickEmotionButton(String emoji, UserEmotion emotion) {
    return GestureDetector(
      onTap: () {
        // Record emotion
        _recordEmotionData(emotion);
        if (mounted && Navigator.canPop(context)) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      },
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 28),
          ),
        ),
      ),
    );
  }

  /// Record emotion data for adaptive difficulty
  Future<void> _recordEmotionData(UserEmotion emotion) async {
    try {
      // Log to analytics
      await _analytics.logEvent(
        eventName: 'emotion_recorded',
        parameters: emotionToData(emotion)
          ..addAll({
            'session_id': widget.sessionId,
            'subject': widget.subject,
            'topic': widget.topic,
          }),
      );

      Logger.info('Emotion recorded: ${emotion.name}');

      // Haptic feedback
      HapticFeedbackService().selectionClick();
    } catch (e) {
      Logger.error('Failed to record emotion: $e');
    }
  }
}
