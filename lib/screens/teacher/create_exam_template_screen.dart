import 'package:flutter/material.dart';
import 'package:flaire/models/exam_template.dart';
import 'package:flaire/models/exam.dart';
import 'package:flaire/services/exam_template_service.dart';
import 'package:flaire/utils/logger.dart';

/// Screen for creating a new exam template
/// Allows teachers to build reusable templates with questions and settings
class CreateExamTemplateScreen extends StatefulWidget {
  final ExamTemplate? template; // For editing existing template

  const CreateExamTemplateScreen({super.key, this.template});

  @override
  State<CreateExamTemplateScreen> createState() =>
      _CreateExamTemplateScreenState();
}

class _CreateExamTemplateScreenState extends State<CreateExamTemplateScreen> {
  final _formKey = GlobalKey<FormState>();
  final ExamTemplateService _templateService = ExamTemplateService();

  // Form controllers
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _durationController;
  late TextEditingController _totalPointsController;
  late TextEditingController _tagsController;

  String _selectedSubject = 'Math';
  String _selectedDifficulty = 'medium';
  bool _isPublic = false;
  bool _isLoading = false;

  final List<String> _subjects = [
    'Math',
    'Science',
    'English',
    'History',
    'Programming',
    'Physics',
    'Chemistry',
    'Biology',
    'Other',
  ];

  final List<String> _difficulties = ['easy', 'medium', 'hard'];

  List<ExamQuestion> _questions = [];
  Map<String, dynamic> _proctoringSettings = {
    'enableCamera': true,
    'enableTabSwitchDetection': true,
    'penaltyPerViolation': 5,
  };
  Map<String, dynamic> _gradingRubric = {
    'aiGrading': true,
    'model': 'claude-sonnet-4.5',
    'strictness': 'medium',
  };

  @override
  void initState() {
    super.initState();

    // Initialize controllers with template data if editing
    _titleController =
        TextEditingController(text: widget.template?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.template?.description ?? '');
    _durationController = TextEditingController(
        text: widget.template?.duration.toString() ?? '60');
    _totalPointsController = TextEditingController(
        text: widget.template?.totalPoints.toString() ?? '100');
    _tagsController =
        TextEditingController(text: widget.template?.tags.join(', ') ?? '');

    if (widget.template != null) {
      _selectedSubject = widget.template!.subject;
      _selectedDifficulty = widget.template!.difficultyLevel;
      _isPublic = widget.template!.isPublic;
      _questions = widget.template!.questions;
      _proctoringSettings = widget.template!.proctoringSettings;
      _gradingRubric = widget.template!.gradingRubric;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _totalPointsController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _saveTemplate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final tags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      final template = ExamTemplate(
        id: widget.template?.id ?? '',
        title: _titleController.text,
        description: _descriptionController.text,
        subject: _selectedSubject,
        difficultyLevel: _selectedDifficulty,
        duration: int.parse(_durationController.text),
        totalPoints: int.parse(_totalPointsController.text),
        questions: _questions,
        proctoringSettings: _proctoringSettings,
        gradingRubric: _gradingRubric,
        tags: tags,
        createdBy: '', // Will be set by service
        createdAt: widget.template?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        usageCount: widget.template?.usageCount ?? 0,
        isPublic: _isPublic,
        isArchived: false,
      );

      if (widget.template == null) {
        // Create new template
        await _templateService.createTemplate(template);
      } else {
        // Update existing template
        await _templateService.updateTemplate(template);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.template == null
                ? 'Template created successfully!'
                : 'Template updated successfully!'),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      Logger.error('Failed to save template: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save template: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addQuestionPlaceholder() {
    // For MVP, just show a message. Full question editor can be added later
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Question editor coming soon! For now, create exam first, then save as template.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template == null
            ? 'Create Exam Template'
            : 'Edit Exam Template'),
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Save Template',
              onPressed: _saveTemplate,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Template Title *',
                hintText: 'e.g., Mid-term Algebra Exam',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Brief description of the template',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Subject
            DropdownButtonFormField<String>(
              value: _selectedSubject,
              decoration: const InputDecoration(
                labelText: 'Subject *',
                border: OutlineInputBorder(),
              ),
              items: _subjects
                  .map((subject) => DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedSubject = value);
                }
              },
            ),
            const SizedBox(height: 16),

            // Difficulty
            DropdownButtonFormField<String>(
              value: _selectedDifficulty,
              decoration: const InputDecoration(
                labelText: 'Difficulty *',
                border: OutlineInputBorder(),
              ),
              items: _difficulties
                  .map((diff) => DropdownMenuItem(
                        value: diff,
                        child: Text(diff[0].toUpperCase() + diff.substring(1)),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedDifficulty = value);
                }
              },
            ),
            const SizedBox(height: 16),

            // Duration and Points
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _durationController,
                    decoration: const InputDecoration(
                      labelText: 'Duration (min) *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Invalid number';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _totalPointsController,
                    decoration: const InputDecoration(
                      labelText: 'Total Points *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Invalid number';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Tags
            TextFormField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                hintText: 'e.g., algebra, equations, graphing',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Public toggle
            SwitchListTile(
              title: const Text('Make Public'),
              subtitle: const Text('Allow other teachers to use this template'),
              value: _isPublic,
              onChanged: (value) {
                setState(() => _isPublic = value);
              },
            ),
            const SizedBox(height: 24),

            // Questions section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.quiz_outlined),
                        const SizedBox(width: 8),
                        const Text(
                          'Questions',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addQuestionPlaceholder,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Question'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_questions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'No questions added yet.\nTip: Create an exam first, then save it as a template.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      ...List.generate(
                        _questions.length,
                        (index) => ListTile(
                          leading: CircleAvatar(
                            child: Text('${index + 1}'),
                          ),
                          title: Text(_questions[index].question),
                          subtitle: Text(
                              '${_questions[index].type} • ${_questions[index].points} pts'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () {
                              setState(() {
                                _questions.removeAt(index);
                              });
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save button (mobile-friendly)
            ElevatedButton(
              onPressed: _isLoading ? null : _saveTemplate,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.template == null
                          ? 'Create Template'
                          : 'Update Template',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
