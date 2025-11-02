// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../services/advanced_ai_service.dart';
import '../../services/message_operations_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/animated_text.dart';
import '../../widgets/ai_image_frame.dart';
import '../../models/ai_tutoring.dart';
import '../../utils/logger.dart';

class AITutoringScreen extends StatefulWidget {
  const AITutoringScreen({super.key});

  @override
  State<AITutoringScreen> createState() => _AITutoringScreenState();
}

class _AITutoringScreenState extends State<AITutoringScreen> {
  final TextEditingController _questionController = TextEditingController();
  final FocusNode _questionFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  // ChatGPT-style services
  final MessageOperationsService _messageOps = MessageOperationsService();
  final FlutterTts _tts = FlutterTts();

  String _selectedSubject = 'general';
  String _selectedDifficulty = 'beginner';
  bool _isLoadingResponse = false;

  // ChatGPT-style state management
  String? _editingSessionId; // Track which session is being edited
  String? _speakingSessionId; // Track which session is being read aloud
  bool _isSpeaking = false;

  // Rate limiting for students
  DateTime? _lastQuestionTime;
  int _questionsInLastHour = 0;
  DateTime? _hourStartTime;
  static const int _maxQuestionsPerHour = 30; // Student-friendly limit
  static const int _minSecondsBetweenQuestions = 3; // Prevent spam

  @override
  void initState() {
    super.initState();
    _loadTutoringHistory();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _questionFocusNode.dispose();
    _scrollController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _loadTutoringHistory() async {
    final service = context.read<AdvancedAIService>();
    await service.getTutoringHistory();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'AI Tutoring',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: Icon(Icons.history, color: context.overlayIconColor),
            onPressed: _showHistoryDialog,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildQuestionInput(),
            Expanded(
              child: Consumer<AdvancedAIService>(
                builder: (context, service, child) {
                  if (service.isLoading && service.tutoringHistory.isEmpty) {
                    return const LoadingWidget();
                  }

                  if (service.hasError && service.tutoringHistory.isEmpty) {
                    return ErrorDisplay(
                      message: service.errorMessage ??
                          'Failed to load tutoring history',
                      onRetry: _loadTutoringHistory,
                    );
                  }

                  final history = service.tutoringHistory;

                  if (history.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: history.length + (_isLoadingResponse ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == history.length && _isLoadingResponse) {
                        return _buildLoadingResponse();
                      }
                      final session = history[index];
                      return _buildTutoringSession(session);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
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
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSubject,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'general', child: Text('General')),
                    DropdownMenuItem(value: 'math', child: Text('Mathematics')),
                    DropdownMenuItem(value: 'science', child: Text('Science')),
                    DropdownMenuItem(value: 'history', child: Text('History')),
                    DropdownMenuItem(
                        value: 'literature', child: Text('Literature')),
                    DropdownMenuItem(
                        value: 'language', child: Text('Language')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSubject = value ?? 'general';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedDifficulty,
                  decoration: const InputDecoration(
                    labelText: 'Difficulty',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'beginner', child: Text('Beginner')),
                    DropdownMenuItem(
                        value: 'intermediate', child: Text('Intermediate')),
                    DropdownMenuItem(
                        value: 'advanced', child: Text('Advanced')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedDifficulty = value ?? 'beginner';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionController,
                  focusNode: _questionFocusNode,
                  decoration: const InputDecoration(
                    hintText: 'Ask your AI tutor anything...',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.help_outline),
                  ),
                  maxLines: 3,
                  onSubmitted: (_) => _askQuestion(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _isLoadingResponse ? null : _askQuestion,
                child: _isLoadingResponse
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school_outlined,
            size: 80,
            color: context.iconSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'Start Learning with AI',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: context.textPrimary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask your AI tutor any question to get personalized help and explanations',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _questionFocusNode.requestFocus(),
            icon: const Icon(Icons.help_outline),
            label: const Text('Ask a Question'),
          ),
        ],
      ),
    );
  }

  Widget _buildTutoringSession(TutoringSession session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.person,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'You',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (session.isPinned) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.push_pin,
                              size: 14,
                              color: Colors.amber.withValues(alpha: 0.8),
                            ),
                          ],
                          if (session.isEdited) ...[
                            const SizedBox(width: 8),
                            Text(
                              '(edited)',
                              style: TextStyle(
                                color: context.textTertiary,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                      // Show edit field if editing this session
                      if (_editingSessionId == session.id)
                        _buildEditQuestionField()
                      else
                        SelectableText(
                          session.question,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(session.difficulty)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    session.difficulty.toUpperCase(),
                    style: TextStyle(
                      color: _getDifficultyColor(session.difficulty),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // AI Response
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.smart_toy,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Tutor',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      // Use animated typewriter for the last (most recent) session
                      if (context
                              .watch<AdvancedAIService>()
                              .tutoringHistory
                              .isNotEmpty &&
                          context
                                  .watch<AdvancedAIService>()
                                  .tutoringHistory
                                  .last
                                  .id ==
                              session.id)
                        AnimatedTypewriterText(
                          text: session.response,
                          style: Theme.of(context).textTheme.bodyMedium ??
                              const TextStyle(),
                          animate: true,
                        )
                      else
                        SelectableText(
                          session.response,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      // Display image if present
                      if (session.imageUrl != null &&
                          session.imageUrl!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        AIImageFrame(
                          imageUrl: session.imageUrl!,
                          caption: 'Generated visual explanation',
                          showActions: true,
                        ),
                      ],
                      if (session.explanation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.infoColor.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: context.infoColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Explanation:',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: context.infoColor,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                session.explanation,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: context.infoColor,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (session.examples.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                AppTheme.successColor.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  AppTheme.successColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Examples:',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.successColor,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              ...session.examples.map((example) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '• $example',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppTheme.successColor,
                                          ),
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Actions
            Row(
              children: [
                // Copy button
                _buildActionButton(
                  icon: Icons.copy,
                  tooltip: 'Copy Response',
                  onTap: () => _copySessionResponse(session),
                ),
                const SizedBox(width: 4),

                // Read Aloud button
                _buildActionButton(
                  icon: _speakingSessionId == session.id && _isSpeaking
                      ? Icons.stop_circle
                      : Icons.volume_up,
                  tooltip: _speakingSessionId == session.id && _isSpeaking
                      ? 'Stop'
                      : 'Read Aloud',
                  isActive: _speakingSessionId == session.id && _isSpeaking,
                  onTap: () => _toggleReadAloud(session),
                ),
                const SizedBox(width: 4),

                // Regenerate button
                _buildActionButton(
                  icon: Icons.refresh,
                  tooltip: 'Regenerate',
                  onTap: () => _regenerateSession(session),
                ),
                const SizedBox(width: 4),

                // Edit question button
                _buildActionButton(
                  icon: Icons.edit,
                  tooltip: 'Edit Question',
                  onTap: () => _startEditQuestion(session),
                ),
                const SizedBox(width: 4),

                // Pin/Unpin button
                _buildActionButton(
                  icon: session.isPinned
                      ? Icons.push_pin
                      : Icons.push_pin_outlined,
                  tooltip: session.isPinned ? 'Unpin' : 'Pin',
                  isActive: session.isPinned,
                  onTap: () => _togglePin(session),
                ),
                const SizedBox(width: 4),

                // Thumbs Up
                _buildActionButton(
                  icon: (session.isHelpful ?? false)
                      ? Icons.thumb_up
                      : Icons.thumb_up_outlined,
                  tooltip: 'Helpful',
                  isActive: session.isHelpful ?? false,
                  onTap: () => _rateResponse(session, true),
                ),
                const SizedBox(width: 4),

                // Thumbs Down
                _buildActionButton(
                  icon: (session.isHelpful == false)
                      ? Icons.thumb_down
                      : Icons.thumb_down_outlined,
                  tooltip: 'Not Helpful',
                  isActive: session.isHelpful == false,
                  onTap: () => _rateResponse(session, false),
                ),

                const Spacer(),

                // More menu
                _buildMoreMenu(session),

                const SizedBox(width: 8),

                // Timestamp
                Text(
                  _formatTimeAgo(session.timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingResponse() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              child: Icon(
                Icons.smart_toy,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Tutor',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Thinking...',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutoring History'),
        content: Consumer<AdvancedAIService>(
          builder: (context, service, child) {
            if (service.tutoringHistory.isEmpty) {
              return const Text('No tutoring sessions yet.');
            }

            return SizedBox(
              width: double.maxFinite,
              height: 300,
              child: ListView.builder(
                itemCount: service.tutoringHistory.length,
                itemBuilder: (context, index) {
                  final session = service.tutoringHistory[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _getDifficultyColor(session.difficulty)
                          .withValues(alpha: 0.1),
                      child: Icon(
                        Icons.help_outline,
                        color: _getDifficultyColor(session.difficulty),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      session.question,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${session.subject} • ${_formatTimeAgo(session.timestamp)}',
                    ),
                    trailing: Icon(
                      session.isHelpful == true
                          ? Icons.thumb_up
                          : session.isHelpful == false
                              ? Icons.thumb_down
                              : Icons.help_outline,
                      color: session.isHelpful == true
                          ? AppTheme.successColor
                          : session.isHelpful == false
                              ? AppTheme.errorColor
                              : context.iconSecondary,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _scrollToSession(session);
                    },
                  );
                },
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _askQuestion() async {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a question')),
      );
      return;
    }

    // Rate limiting check
    final now = DateTime.now();

    // Check minimum time between questions (anti-spam)
    if (_lastQuestionTime != null) {
      final secondsSinceLastQuestion =
          now.difference(_lastQuestionTime!).inSeconds;
      if (secondsSinceLastQuestion < _minSecondsBetweenQuestions) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please wait ${_minSecondsBetweenQuestions - secondsSinceLastQuestion} seconds before asking another question',
            ),
            backgroundColor: context.warningColor,
          ),
        );
        return;
      }
    }

    // Check hourly limit
    if (_hourStartTime == null ||
        now.difference(_hourStartTime!).inHours >= 1) {
      // Reset hourly counter
      _hourStartTime = now;
      _questionsInLastHour = 0;
    }

    if (_questionsInLastHour >= _maxQuestionsPerHour) {
      final resetTime = _hourStartTime!.add(const Duration(hours: 1));
      final minutesUntilReset = resetTime.difference(now).inMinutes;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Question Limit Reached'),
          content: Text(
            'You\'ve reached the limit of $_maxQuestionsPerHour questions per hour.\n\n'
            'This helps ensure quality learning and prevents server overload.\n\n'
            'Your limit will reset in $minutesUntilReset minutes.\n\n'
            'In the meantime, review your previous answers!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final service = context.read<AdvancedAIService>();

    setState(() {
      _isLoadingResponse = true;
    });

    try {
      await service.askTutoringQuestion(
        question: _questionController.text.trim(),
        subject: _selectedSubject,
        difficulty: _selectedDifficulty,
      );

      // Update rate limiting counters
      _lastQuestionTime = now;
      _questionsInLastHour++;

      if (mounted) {
        _questionController.clear();
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get AI response: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingResponse = false;
        });
      }
    }
  }

  Future<void> _rateResponse(TutoringSession session, bool isHelpful) async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.rateTutoringResponse(session.id, isHelpful);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thank you for your feedback!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit feedback: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToSession(TutoringSession session) {
    final service = context.read<AdvancedAIService>();
    final index = service.tutoringHistory.indexOf(session);

    if (index != -1 && _scrollController.hasClients) {
      _scrollController.animateTo(
        index * 200.0, // Approximate height per session
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return AppTheme.successColor;
      case 'intermediate':
        return context.warningColor;
      case 'advanced':
        return AppTheme.errorColor;
      default:
        return context.iconSecondary;
    }
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  // ============================================================================
  // ChatGPT-Style Message Operations (Adapted for Tutoring Sessions)
  // ============================================================================

  /// Copy session response to clipboard
  void _copySessionResponse(TutoringSession session) {
    Clipboard.setData(ClipboardData(text: session.response));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Toggle read aloud (Text-to-Speech)
  Future<void> _toggleReadAloud(TutoringSession session) async {
    try {
      if (_speakingSessionId == session.id && _isSpeaking) {
        // Stop speaking
        await _tts.stop();
        setState(() {
          _speakingSessionId = null;
          _isSpeaking = false;
        });
      } else {
        // Start speaking
        setState(() {
          _speakingSessionId = session.id;
          _isSpeaking = true;
        });

        await _tts.setLanguage("en-US");
        await _tts.setSpeechRate(0.5);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);

        _tts.setCompletionHandler(() {
          if (mounted) {
            setState(() {
              _speakingSessionId = null;
              _isSpeaking = false;
            });
          }
        });

        // Speak the response and explanation
        String textToSpeak = session.response;
        if (session.explanation.isNotEmpty) {
          textToSpeak += '\n\nExplanation: ${session.explanation}';
        }
        await _tts.speak(textToSpeak);
      }
    } catch (e) {
      Logger.error('TTS failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to read aloud')),
      );
      setState(() {
        _speakingSessionId = null;
        _isSpeaking = false;
      });
    }
  }

  /// Regenerate AI response
  Future<void> _regenerateSession(TutoringSession session) async {
    try {
      setState(() => _isLoadingResponse = true);

      final service = context.read<AdvancedAIService>();

      // Remove old session
      service.tutoringHistory.remove(session);

      // Generate new response
      await service.askTutoringQuestion(
        question: session.question,
        subject: session.subject,
        difficulty: session.difficulty,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Response regenerated successfully!')),
      );

      _scrollToBottom();
    } catch (e) {
      Logger.error('Regeneration failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to regenerate response')),
      );
    } finally {
      setState(() => _isLoadingResponse = false);
    }
  }

  /// Start editing a question
  void _startEditQuestion(TutoringSession session) {
    setState(() {
      _editingSessionId = session.id;
      _questionController.text = session.question;
      _questionFocusNode.requestFocus();
    });
  }

  /// Save edited question and resend
  Future<void> _saveEditedQuestion(String newQuestion) async {
    if (newQuestion.trim().isEmpty || _editingSessionId == null) return;

    try {
      final service = context.read<AdvancedAIService>();
      final sessionIndex = service.tutoringHistory.indexWhere(
        (s) => s.id == _editingSessionId,
      );

      if (sessionIndex == -1) return;

      final oldSession = service.tutoringHistory[sessionIndex];

      // Save original question if not already saved
      final originalQuestion =
          oldSession.originalQuestion ?? oldSession.question;

      // Remove old session and its response
      service.tutoringHistory.removeAt(sessionIndex);

      // Clear state
      setState(() {
        _editingSessionId = null;
        _questionController.clear();
      });

      // Ask new question
      await service.askTutoringQuestion(
        question: newQuestion,
        subject: oldSession.subject,
        difficulty: oldSession.difficulty,
      );

      // Mark as edited if the new session was created
      if (service.tutoringHistory.isNotEmpty) {
        final lastSession = service.tutoringHistory.last;
        final updatedSession = lastSession.copyWith(
          isEdited: true,
          originalQuestion: originalQuestion,
        );
        service.tutoringHistory[service.tutoringHistory.length - 1] =
            updatedSession;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question edited and resent!')),
      );

      _scrollToBottom();
    } catch (e) {
      Logger.error('Edit question failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to edit question')),
      );
    }
  }

  /// Cancel editing
  void _cancelEdit() {
    setState(() {
      _editingSessionId = null;
      _questionController.clear();
    });
  }

  /// Share session
  Future<void> _shareSession(TutoringSession session) async {
    try {
      String shareText =
          'FLAIRE AI Tutor - ${session.subject.toUpperCase()}\n\n';
      shareText += 'Q: ${session.question}\n\n';
      shareText += 'A: ${session.response}\n\n';
      if (session.explanation.isNotEmpty) {
        shareText += 'Explanation: ${session.explanation}\n\n';
      }
      shareText += 'Powered by FLAIRE - Your AI Learning Companion';

      await Share.share(
        shareText,
        subject: 'AI Tutoring Session - ${session.subject}',
      );
    } catch (e) {
      Logger.error('Share failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to share session')),
      );
    }
  }

  /// Delete session
  Future<void> _deleteSession(TutoringSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text('Delete Session?',
            style: TextStyle(color: context.textPrimary)),
        content: Text(
          'This action cannot be undone.',
          style: TextStyle(color: context.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final service = context.read<AdvancedAIService>();
      service.tutoringHistory.remove(session);
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session deleted')),
      );
    } catch (e) {
      Logger.error('Delete failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete session')),
      );
    }
  }

  /// Report inappropriate content
  Future<void> _reportSession(TutoringSession session) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text('Report Content',
            style: TextStyle(color: context.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Inappropriate Content',
                  style: TextStyle(color: context.textPrimary)),
              onTap: () => Navigator.pop(context, 'inappropriate'),
            ),
            ListTile(
              title: Text('Harmful Information',
                  style: TextStyle(color: context.textPrimary)),
              onTap: () => Navigator.pop(context, 'harmful'),
            ),
            ListTile(
              title: Text('Incorrect Information',
                  style: TextStyle(color: context.textPrimary)),
              onTap: () => Navigator.pop(context, 'incorrect'),
            ),
            ListTile(
              title:
                  Text('Other', style: TextStyle(color: context.textPrimary)),
              onTap: () => Navigator.pop(context, 'other'),
            ),
          ],
        ),
      ),
    );

    if (reason == null) return;

    try {
      // Submit report to backend
      await _messageOps.reportMessage(session.id, reason);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted. Thank you!')),
      );
    } catch (e) {
      Logger.error('Report failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit report')),
      );
    }
  }

  /// Toggle pin status
  Future<void> _togglePin(TutoringSession session) async {
    try {
      final service = context.read<AdvancedAIService>();
      final sessionIndex =
          service.tutoringHistory.indexWhere((s) => s.id == session.id);

      if (sessionIndex == -1) return;

      final newPinStatus = !session.isPinned;

      // Update locally
      final updatedSession = session.copyWith(isPinned: newPinStatus);
      service.tutoringHistory[sessionIndex] = updatedSession;
      setState(() {});

      // Update backend
      await _messageOps.togglePin(session.id, newPinStatus);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(newPinStatus ? '📌 Session pinned!' : 'Session unpinned'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      Logger.error('Toggle pin failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to pin session')),
      );
    }
  }

  /// Build action button for sessions
  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    bool isActive = false,
  }) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primaryColor.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isActive ? AppTheme.primaryColor : context.iconSecondary,
        ),
      ),
    );

    return tooltip != null ? Tooltip(message: tooltip, child: button) : button;
  }

  /// Build edit question field
  Widget _buildEditQuestionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: context.infoColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.infoColor.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: _questionController,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: null,
            decoration: const InputDecoration(
              hintText: 'Edit your question...',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(12),
            ),
            autofocus: false,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: _cancelEdit,
              child: Text(
                'Cancel',
                style: TextStyle(color: context.textSecondary),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _saveEditedQuestion(_questionController.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: context.onPrimaryColor,
              ),
              child: const Text('Save & Resend'),
            ),
          ],
        ),
      ],
    );
  }

  /// Build more menu for sessions
  Widget _buildMoreMenu(TutoringSession session) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: 20, color: context.iconSecondary),
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        switch (value) {
          case 'share':
            await _shareSession(session);
            break;
          case 'pin':
            await _togglePin(session);
            break;
          case 'delete':
            await _deleteSession(session);
            break;
          case 'report':
            await _reportSession(session);
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.share, size: 18, color: context.iconPrimary),
              const SizedBox(width: 12),
              Text('Share', style: TextStyle(color: context.textPrimary)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'pin',
          child: Row(
            children: [
              Icon(
                session.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                size: 18,
                color: Colors.amber.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 12),
              Text(
                session.isPinned ? 'Unpin' : 'Pin',
                style: TextStyle(color: context.textPrimary),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, size: 18, color: AppTheme.errorColor),
              const SizedBox(width: 12),
              Text('Delete', style: TextStyle(color: AppTheme.errorColor)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              Icon(Icons.flag, size: 18, color: context.warningColor),
              const SizedBox(width: 12),
              Text('Report', style: TextStyle(color: context.warningColor)),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // End of ChatGPT-Style Message Operations
  // ============================================================================
}
