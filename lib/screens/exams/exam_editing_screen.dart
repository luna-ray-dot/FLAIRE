import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../models/exam.dart';
import '../../services/integration_service.dart';
import '../../providers/exam_provider.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/firebase_config.dart';
import '../../models/presence.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';

class ExamEditingScreen extends StatefulWidget {
  const ExamEditingScreen({
    super.key,
    required this.examId,
  });
  final String examId;

  @override
  State<ExamEditingScreen> createState() => _ExamEditingScreenState();
}

class _ExamEditingScreenState extends State<ExamEditingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<PresenceParticipant> _participants = [];
  Timer? _presenceTimer;

  String _selectedSubject = '';
  String _selectedDifficulty = 'medium';
  int _timeLimit = 60; // minutes
  int _questionCount = 0;
  bool _isRandomized = true; // stored via settings.randomize if used
  bool _allowReview = true; // stored via settings.allowReview if used
  bool _showResults = true; // stored via settings.showResults if used
  bool _isLoading = false;
  Exam? _exam;
  Stream<Exam?>? _examStream;
  Stream<List<PresenceParticipant>>? _presenceStream;
  final AnalyticsService _analytics = AnalyticsService();

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
    'English',
    'History',
    'Geography',
  ];

  final List<String> _difficulties = [
    'Easy',
    'Medium',
    'Hard',
  ];

  @override
  void initState() {
    super.initState();
    final integration = context.read<IntegrationService>();
    _examStream = integration.streamExamById(widget.examId);

    // Presence: if authenticated, join presence and start heartbeat
    final userId = FirebaseConfig.userId;
    if (userId != null) {
      _presenceStream = integration.streamExamPresence(widget.examId);
      _presenceStream!.listen((list) {
        if (mounted)
          setState(() => _participants
            ..clear()
            ..addAll(list));
      });

      final displayName = FirebaseConfig.userDisplayName ?? 'You';
      final color = _deriveColorFromUserId(userId);
      // fire and forget join
      integration.joinExamPresence(
        examId: widget.examId,
        participant: PresenceParticipant(
          userId: userId,
          displayName: displayName,
          color: color,
          active: true,
          lastSeen: DateTime.now(),
        ),
      );

      _presenceTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        integration.heartbeatExamPresence(
            examId: widget.examId, userId: userId);
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    final userId = FirebaseConfig.userId;
    if (userId != null) {
      context
          .read<IntegrationService>()
          .leaveExamPresence(examId: widget.examId, userId: userId);
    }
    _presenceTimer?.cancel();
    super.dispose();
  }

  String _deriveColorFromUserId(String userId) {
    // Simple deterministic color pick from userId hash
    final hash = userId.codeUnits.fold<int>(0, (p, c) => (p + c) & 0xFFFFFF);
    final hex = (hash | 0x404040) & 0xFFFFFF; // ensure not too dark
    final s = hex.toRadixString(16).padLeft(6, '0').toUpperCase();
    return '#$s';
  }

  void _hydrateFromExam(Exam e) {
    _exam = e;
    _titleController.text = e.title;
    _descriptionController.text = e.instructions;
    _selectedSubject = e.subject;
    _timeLimit = e.timeLimit;
    _questionCount = e.questions.length;
    // Optional settings map compatibility
    _isRandomized =
        (e.analysis?['settings']?['randomize'] as bool?) ?? _isRandomized;
    _allowReview =
        (e.analysis?['settings']?['allowReview'] as bool?) ?? _allowReview;
    _showResults =
        (e.analysis?['settings']?['showResults'] as bool?) ?? _showResults;
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Edit Exam',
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
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_participants.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: _buildPresenceChips(),
            ),
        ],
      ),
      body: StreamBuilder<Exam?>(
        stream: _examStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingWidget());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load exam: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Exam not found'));
          }
          if (_exam == null || _exam!.id != snapshot.data!.id) {
            // first hydration or changed
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() => _hydrateFromExam(snapshot.data!));
            });
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildBasicInfoSection(),
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildSettingsSection(),
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildQuestionsSection(),
                  const SizedBox(height: AppTheme.spacingXL),
                  _buildActionButtons(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Edit Exam',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Modify your exam settings and questions',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildBasicInfoSection() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Basic Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingM),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Exam Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an exam title';
                }
                return null;
              },
            ),
            const SizedBox(height: AppTheme.spacingM),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a description';
                }
                return null;
              },
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: _subjects.map((subject) {
                      return DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSubject = value ?? _selectedSubject;
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      border: OutlineInputBorder(),
                    ),
                    items: _difficulties.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Text(difficulty),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDifficulty = value ?? _selectedDifficulty;
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exam Settings',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: _timeLimit.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Time Limit (minutes)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.timer),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      _timeLimit = int.tryParse(value) ?? 60;
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: TextFormField(
                    initialValue: _questionCount.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Question Count',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.quiz),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      _questionCount = int.tryParse(value) ?? _questionCount;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            SwitchListTile(
              title: const Text('Randomize Questions'),
              subtitle: const Text('Shuffle question order for each student'),
              value: _isRandomized,
              onChanged: (value) {
                setState(() {
                  _isRandomized = value;
                });
              },
              activeThumbColor: AppTheme.primaryColor,
            ),
            SwitchListTile(
              title: const Text('Allow Review'),
              subtitle: const Text(
                  'Let students review their answers before submission'),
              value: _allowReview,
              onChanged: (value) {
                setState(() {
                  _allowReview = value;
                });
              },
              activeThumbColor: AppTheme.primaryColor,
            ),
            SwitchListTile(
              title: const Text('Show Results'),
              subtitle:
                  const Text('Display results immediately after submission'),
              value: _showResults,
              onChanged: (value) {
                setState(() {
                  _showResults = value;
                });
              },
              activeThumbColor: AppTheme.primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionsSection() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Questions',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: _openAIGenerateDialog,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate with AI'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingS),
                  ElevatedButton.icon(
                    onPressed: _addQuestion,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Question'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            _buildQuestionList(),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionList() {
    final questions = _exam?.questions ?? const <ExamQuestion>[];

    if (questions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spacingXL),
        child: Column(
          children: [
            Icon(
              Icons.quiz,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'No questions added yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Add questions to create your exam',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[500],
                  ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: questions.map((q) => _buildQuestionCard(q)).toList(),
    );
  }

  Future<void> _openAIGenerateDialog() async {
    if (_exam == null) return;
    final sourceController = TextEditingController();
    final countController = TextEditingController(text: '5');
    String difficulty = _selectedDifficulty.toLowerCase();
    String subject = _selectedSubject.isNotEmpty ? _selectedSubject : 'General';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate Questions with AI'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: sourceController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Paste source text or write a prompt',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of questions (1-20)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: difficulty,
                items: const [
                  DropdownMenuItem(value: 'easy', child: Text('Easy')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'hard', child: Text('Hard')),
                ],
                onChanged: (v) => difficulty = v ?? difficulty,
                decoration: const InputDecoration(labelText: 'Difficulty'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: subject,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => subject = v.trim().isEmpty ? subject : v,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Generate'),
          ),
        ],
      ),
    ).then((confirmed) async {
      if (confirmed == true) {
        final text = sourceController.text.trim();
        final count = int.tryParse(countController.text.trim()) ?? 5;
        if (text.isEmpty || count <= 0) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enter source text and a valid count'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
          return;
        }

        setState(() => _isLoading = true);
        try {
          final integration = context.read<IntegrationService>();
          final res = await integration.generateExamQuestions(
            examId: _exam!.id,
            sourceText: text,
            count: count.clamp(1, 20),
            difficulty: difficulty,
            subject: subject,
          );
          if (res.isError) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Generation failed: ${res.errorMessage}'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
            return;
          }
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Added ${res.data} AI-generated questions'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $e'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      }
    });
  }

  Widget _buildQuestionCard(ExamQuestion question) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryColor,
          child: Text(
            question.id.isNotEmpty
                ? question.id.substring(0, 2).toUpperCase()
                : 'Q',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          question.question,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(question.type),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _editQuestion(question.id),
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Question',
            ),
            IconButton(
              onPressed: () => _deleteQuestion(question.id),
              icon: const Icon(Icons.delete),
              tooltip: 'Delete Question',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        LoadingButton(
          onPressed: _isLoading ? null : _saveExam,
          isLoading: _isLoading,
          text: 'Save Changes',
          backgroundColor: AppTheme.primaryColor,
          fullWidth: true,
        ),
        const SizedBox(height: AppTheme.spacingM),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _previewExam,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  minimumSize: const Size(0, 48),
                ),
                child: const Text('Preview'),
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey,
                  side: const BorderSide(color: Colors.grey),
                  minimumSize: const Size(0, 48),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _saveExam() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final provider = context.read<ExamProvider>();
      final updates = <String, dynamic>{
        'title': _titleController.text.trim(),
        'instructions': _descriptionController.text.trim(),
        'subject': _selectedSubject,
        'timeLimit': _timeLimit,
        'difficultyDistribution': {
          // simple mapping for single difficulty selection
          'easy': _selectedDifficulty == 'easy' ? 100 : 0,
          'medium': _selectedDifficulty == 'medium' ? 100 : 0,
          'hard': _selectedDifficulty == 'hard' ? 100 : 0,
        },
        'analysis': {
          // tuck settings here until a dedicated field exists
          'settings': {
            'randomize': _isRandomized,
            'allowReview': _allowReview,
            'showResults': _showResults,
          }
        },
      };
      final res = await provider.updateExam(widget.examId, updates);
      if (res.isError) throw Exception(res.errorMessage);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Exam updated successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating exam: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _addQuestion() async {
    if (_exam == null) return;
    // Navigate to existing AddEditQuestionScreen if desired. For now, add a minimal placeholder dialog to collect question text
    final textController = TextEditingController();
    String type = 'multiple_choice';
    int points = 1;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Question'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textController,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: type,
              items: const [
                DropdownMenuItem(
                    value: 'multiple_choice', child: Text('Multiple Choice')),
                DropdownMenuItem(
                    value: 'true_false', child: Text('True/False')),
                DropdownMenuItem(
                    value: 'short_answer', child: Text('Short Answer')),
              ],
              onChanged: (v) => type = v ?? 'multiple_choice',
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: points.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Points'),
              onChanged: (v) => points = int.tryParse(v) ?? 1,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((confirmed) async {
      if (confirmed == true) {
        final q = ExamQuestion(
          id: '',
          type: type,
          question: textController.text.trim(),
          options: type == 'multiple_choice'
              ? <String>['Option 1', 'Option 2', 'Option 3', 'Option 4']
              : <String>[],
          correctAnswer: type == 'true_false'
              ? 'true'
              : (type == 'multiple_choice' ? 'Option 1' : ''),
          points: points,
          difficulty: _selectedDifficulty,
          topic: '',
          explanation: '',
          hints: const <String>[],
        );
        final integration = context.read<IntegrationService>();
        final res = await integration.addQuestionToExam(_exam!.id, q);
        if (res.isError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('Failed to add question: ${res.errorMessage}'),
                  backgroundColor: AppTheme.errorColor),
            );
          }
        } else {
          // ignore: unawaited_futures
          _analytics.logEvent(
              eventName: AnalyticsEvents.examQuestionAdded,
              parameters: {
                'exam_id': widget.examId,
                'type': type,
                'points': points,
              });
        }
      }
    });
  }

  Future<void> _editQuestion(String questionId) async {
    if (_exam == null) return;
    final q = _exam!.questions.firstWhere((e) => e.id == questionId,
        orElse: () => _exam!.questions.first);
    final textController = TextEditingController(text: q.question);
    String type = q.type;
    int points = q.points;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Question'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textController,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: type,
              items: const [
                DropdownMenuItem(
                    value: 'multiple_choice', child: Text('Multiple Choice')),
                DropdownMenuItem(
                    value: 'true_false', child: Text('True/False')),
                DropdownMenuItem(
                    value: 'short_answer', child: Text('Short Answer')),
              ],
              onChanged: (v) => type = v ?? q.type,
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: points.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Points'),
              onChanged: (v) => points = int.tryParse(v) ?? q.points,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ).then((confirmed) async {
      if (confirmed == true) {
        final updated = q.copyWith(
          question: textController.text.trim(),
          type: type,
          points: points,
        );
        final integration = context.read<IntegrationService>();
        final res = await integration.updateQuestionInExam(_exam!.id, updated);
        if (res.isError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content:
                      Text('Failed to update question: ${res.errorMessage}'),
                  backgroundColor: AppTheme.errorColor),
            );
          }
        } else {
          // ignore: unawaited_futures
          _analytics.logEvent(
              eventName: AnalyticsEvents.examQuestionEdited,
              parameters: {
                'exam_id': widget.examId,
                'type': type,
                'points': points,
              });
        }
      }
    });
  }

  void _deleteQuestion(String questionId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: const Text('Are you sure you want to delete this question?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              final integration = context.read<IntegrationService>();
              integration
                  .deleteQuestionFromExam(widget.examId, questionId)
                  .then((res) {
                if (res.isError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Failed to delete: ${res.errorMessage}'),
                        backgroundColor: AppTheme.errorColor),
                  );
                } else {
                  // ignore: unawaited_futures
                  _analytics.logEvent(
                      eventName: AnalyticsEvents.examQuestionDeleted,
                      parameters: {
                        'exam_id': widget.examId,
                        'question_id': questionId,
                      });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Question deleted successfully'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              });
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _previewExam() {
    if (_exam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam data is still loading...')),
      );
      return;
    }

    // Show preview dialog with exam summary
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exam Preview'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Title: ${_exam!.title}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Subject: ${_exam!.subject}'),
              Text('Duration: ${_exam!.durationMinutes} minutes'),
              Text('Total Questions: ${_exam!.questions.length}'),
              const Divider(height: 24),
              const Text('Questions:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._exam!.questions.asMap().entries.map((entry) {
                final index = entry.key;
                final q = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${index + 1}. ${q.question}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('Type: ${q.type}',
                          style: const TextStyle(fontSize: 12)),
                      Text('Points: ${q.points}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Starting exam in preview mode...')),
              );
              // Real implementation: navigate to exam taking screen in preview mode
            },
            child: const Text('Start Preview'),
          ),
        ],
      ),
    );
  }

  Widget _buildPresenceChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _participants.map((p) {
          return Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Chip(
              avatar: CircleAvatar(
                radius: 10,
                backgroundColor: _parseHexColor(p.color).withValues(alpha: 0.9),
                child: Text(
                  p.displayName.isNotEmpty
                      ? p.displayName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
              label: Text(
                p.displayName,
                style: ResponsiveTypography.label2(context),
              ),
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              shape: StadiumBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _parseHexColor(String hex) {
    final normalized = hex.replaceFirst('#', '');
    final value = int.tryParse(normalized, radix: 16) ?? 0x888888;
    return Color(0xFF000000 | value);
  }
}
