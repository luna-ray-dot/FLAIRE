import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/exam_service.dart';
import '../../models/exam.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';

class AddEditQuestionScreen extends StatefulWidget {
  const AddEditQuestionScreen({
    super.key,
    required this.exam,
    this.question,
  });

  final Exam exam;
  final ExamQuestion? question;

  @override
  State<AddEditQuestionScreen> createState() => _AddEditQuestionScreenState();
}

class _AddEditQuestionScreenState extends State<AddEditQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _explanationController = TextEditingController();
  final _pointsController = TextEditingController();

  bool _isLoading = false;
  String _selectedType = 'multiple_choice';
  String _selectedDifficulty = 'medium';
  List<String> _options = ['', '', '', ''];
  String _correctAnswer = '0';
  String _correctTextAnswer = '';

  @override
  void initState() {
    super.initState();
    if (widget.question != null) {
      _loadQuestionData();
    }
  }

  void _loadQuestionData() {
    final q = widget.question!;
    _questionController.text = q.question;
    _explanationController.text = q.explanation;
    _pointsController.text = q.points.toString();
    _selectedType = q.type;
    _selectedDifficulty = q.difficulty;

    if (q.type == 'multiple_choice') {
      _options = List.from(q.options);
      final idx = _options.indexOf(q.correctAnswer);
      _correctAnswer = (idx >= 0 ? idx : 0).toString();
    } else if (q.type == 'true_false') {
      _correctAnswer = q.correctAnswer;
    } else {
      _correctTextAnswer = q.correctAnswer;
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _explanationController.dispose();
    _pointsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.question == null ? 'Add Question' : 'Edit Question',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveQuestion,
              child: const Text('Save'),
            ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const LoadingWidget()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBasicInfo(),
                      const SizedBox(height: 24),
                      _buildQuestionContent(),
                      const SizedBox(height: 24),
                      _buildAnswerSection(),
                      const SizedBox(height: 24),
                      _buildExplanationSection(),
                      const SizedBox(height: 24),
                      _buildPreviewSection(),
                      const SizedBox(
                          height: 100), // Space for floating action button
                    ],
                  ),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveQuestion,
        icon: const Icon(Icons.save),
        label: const Text('Save Question'),
      ),
    );
  }

  Widget _buildBasicInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Question Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'multiple_choice',
                          child: Text('Multiple Choice')),
                      DropdownMenuItem(
                          value: 'true_false', child: Text('True/False')),
                      DropdownMenuItem(
                          value: 'short_answer', child: Text('Short Answer')),
                      DropdownMenuItem(value: 'essay', child: Text('Essay')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value ?? 'multiple_choice';
                        if (_selectedType != 'multiple_choice') {
                          _options = ['', '', '', ''];
                          _correctAnswer = '0';
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'easy', child: Text('Easy')),
                      DropdownMenuItem(value: 'medium', child: Text('Medium')),
                      DropdownMenuItem(value: 'hard', child: Text('Hard')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedDifficulty = value ?? 'medium';
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pointsController,
              decoration: const InputDecoration(
                labelText: 'Points',
                border: OutlineInputBorder(),
                suffixText: 'points',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter points';
                }
                final points = int.tryParse(value);
                if (points == null || points <= 0) {
                  return 'Please enter a valid number of points';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionContent() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question Content',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'Enter your question here...',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a question';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Answer',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (_selectedType == 'multiple_choice') ...[
              _buildMultipleChoiceOptions(),
            ] else if (_selectedType == 'true_false') ...[
              _buildTrueFalseOptions(),
            ] else ...[
              _buildTextAnswer(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleChoiceOptions() {
    return Column(
      children: [
        Text(
          'Answer Options',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        ..._options.asMap().entries.map((entry) {
          final index = entry.key;
          final option = entry.value;
          final isCorrect = _correctAnswer == index.toString();

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCorrect
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isCorrect
                    ? Colors.green.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _correctAnswer = index.toString();
                    });
                  },
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCorrect ? Colors.green : Colors.grey,
                        width: 2,
                      ),
                      color: isCorrect ? Colors.green : Colors.transparent,
                    ),
                    child: isCorrect
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: option,
                    decoration: InputDecoration(
                      labelText: 'Option ${String.fromCharCode(65 + index)}',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onChanged: (value) {
                      _options[index] = value;
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter option ${String.fromCharCode(65 + index)}';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 12),
        Text(
          'Select the correct answer by tapping the circle next to the option.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildTrueFalseOptions() {
    return Column(
      children: [
        Text(
          'Select the correct answer',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _correctAnswer = 'true';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _correctAnswer == 'true'
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _correctAnswer == 'true'
                          ? Colors.green
                          : Colors.grey.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: _correctAnswer == 'true'
                            ? Colors.green
                            : Colors.grey,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'True',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _correctAnswer == 'true'
                              ? Colors.green
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _correctAnswer = 'false';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _correctAnswer == 'false'
                        ? Colors.red.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _correctAnswer == 'false'
                          ? Colors.red
                          : Colors.grey.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.cancel,
                        color: _correctAnswer == 'false'
                            ? Colors.red
                            : Colors.grey,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'False',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _correctAnswer == 'false'
                              ? Colors.red
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextAnswer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Correct Answer',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: _correctTextAnswer,
          decoration: InputDecoration(
            labelText:
                _selectedType == 'essay' ? 'Sample Answer' : 'Correct Answer',
            hintText: _selectedType == 'essay'
                ? 'Provide a sample answer or key points...'
                : 'Enter the correct answer...',
            border: const OutlineInputBorder(),
          ),
          maxLines: _selectedType == 'essay' ? 6 : 3,
          onChanged: (value) => _correctTextAnswer = value,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter the correct answer';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildExplanationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explanation (Optional)',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _explanationController,
              decoration: const InputDecoration(
                labelText: 'Explanation',
                hintText: 'Provide an explanation for the correct answer...',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 8),
            Text(
              'This explanation will be shown to students after they answer the question.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getQuestionTypeColor(_selectedType)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _selectedType.toUpperCase(),
                          style: TextStyle(
                            color: _getQuestionTypeColor(_selectedType),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(_selectedDifficulty)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _selectedDifficulty.toUpperCase(),
                          style: TextStyle(
                            color: _getDifficultyColor(_selectedDifficulty),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_pointsController.text.isEmpty ? '0' : _pointsController.text} pts',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _questionController.text.isEmpty
                        ? 'Question preview...'
                        : _questionController.text,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (_selectedType == 'multiple_choice' &&
                      _options.any((opt) => opt.isNotEmpty)) ...[
                    const SizedBox(height: 12),
                    ..._options
                        .asMap()
                        .entries
                        .where((e) => e.value.isNotEmpty)
                        .map((entry) {
                      final index = entry.key;
                      final option = entry.value;
                      final isCorrect = _correctAnswer == index.toString();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isCorrect
                                ? Colors.green.withValues(alpha: 0.3)
                                : Colors.grey.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${String.fromCharCode(65 + index)}.',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color:
                                    isCorrect ? Colors.green : Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                option,
                                style: TextStyle(
                                  color: isCorrect
                                      ? Colors.green[800]
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                            if (isCorrect)
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 16,
                              ),
                          ],
                        ),
                      );
                    }),
                  ] else if (_selectedType == 'true_false') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _correctAnswer == 'true'
                                ? Colors.green.withValues(alpha: 0.1)
                                : Colors.grey.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _correctAnswer == 'true'
                                  ? Colors.green
                                  : Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Text(
                            'True',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _correctAnswer == 'false'
                                ? Colors.red.withValues(alpha: 0.1)
                                : Colors.grey.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _correctAnswer == 'false'
                                  ? Colors.red
                                  : Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Text(
                            'False',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final service = context.read<ExamService>();
      String computedCorrectAnswer;
      if (_selectedType == 'multiple_choice') {
        final idx = int.tryParse(_correctAnswer) ?? 0;
        computedCorrectAnswer =
            (idx >= 0 && idx < _options.length) ? _options[idx] : '';
      } else if (_selectedType == 'true_false') {
        computedCorrectAnswer = _correctAnswer;
      } else {
        computedCorrectAnswer = _correctTextAnswer;
      }

      final question = ExamQuestion(
        id: widget.question?.id ?? '',
        type: _selectedType,
        question: _questionController.text.trim(),
        options: _selectedType == 'multiple_choice' ? _options : <String>[],
        correctAnswer: computedCorrectAnswer,
        points: int.parse(_pointsController.text),
        difficulty: _selectedDifficulty,
        topic: '',
        explanation: _explanationController.text.trim(),
        hints: const <String>[],
        userAnswer: null,
        isCorrect: null,
        timeSpent: null,
        answeredAt: null,
      );

      if (widget.question == null) {
        await service.addQuestionToExam(widget.exam.id, question);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Question added successfully!')),
          );
        }
      } else {
        await service.updateQuestion(widget.exam.id, question);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Question updated successfully!')),
          );
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save question: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _getQuestionTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'multiple_choice':
        return Colors.blue;
      case 'true_false':
        return Colors.green;
      case 'short_answer':
        return Colors.orange;
      case 'essay':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
