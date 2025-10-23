// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../services/advanced_ai_service.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../models/ai_tutoring.dart';
import '../../widgets/ui/glass_card.dart';

class AITutoringScreen extends StatefulWidget {
  const AITutoringScreen({super.key});

  @override
  State<AITutoringScreen> createState() => _AITutoringScreenState();
}

class _AITutoringScreenState extends State<AITutoringScreen> {
  final TextEditingController _questionController = TextEditingController();
  final FocusNode _questionFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  String _selectedSubject = 'general';
  String _selectedDifficulty = 'beginner';
  bool _isLoadingResponse = false;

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
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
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
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Start Learning with AI',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask your AI tutor any question to get personalized help and explanations',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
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
                      Text(
                        'You',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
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
                  backgroundColor: Colors.blue.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.smart_toy,
                    color: Colors.blue,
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
                      Text(
                        session.response,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (session.explanation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.blue.withValues(alpha: 0.2),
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
                                      color: Colors.blue[700],
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                session.explanation,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Colors.blue[600],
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
                            color: Colors.green.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.2),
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
                                      color: Colors.green[700],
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
                                            color: Colors.green[600],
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
                IconButton(
                  onPressed: () => _rateResponse(session, true),
                  icon: Icon(
                    (session.isHelpful ?? false)
                        ? Icons.thumb_up
                        : Icons.thumb_up_outlined,
                    color: (session.isHelpful ?? false)
                        ? Colors.green
                        : Colors.grey,
                  ),
                ),
                IconButton(
                  onPressed: () => _rateResponse(session, false),
                  icon: Icon(
                    (session.isHelpful == false)
                        ? Icons.thumb_down
                        : Icons.thumb_down_outlined,
                    color:
                        (session.isHelpful == false) ? Colors.red : Colors.grey,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTimeAgo(session.timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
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
              backgroundColor: Colors.blue.withValues(alpha: 0.1),
              child: const Icon(
                Icons.smart_toy,
                color: Colors.blue,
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
                              color: Colors.grey[600],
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
                          ? Colors.green
                          : session.isHelpful == false
                              ? Colors.red
                              : Colors.grey,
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
        return Colors.green;
      case 'intermediate':
        return Colors.orange;
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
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
}
