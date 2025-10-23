import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/study_provider.dart';
import '../providers/auth_provider.dart';
import '../models/subject.dart';
import '../utils/logger.dart';

class QuickFlashcardCreator extends StatefulWidget {
  const QuickFlashcardCreator({
    super.key,
    this.subjectId,
    this.onFlashcardCreated,
  });
  final String? subjectId;
  final VoidCallback? onFlashcardCreated;

  @override
  State<QuickFlashcardCreator> createState() => _QuickFlashcardCreatorState();
}

class _QuickFlashcardCreatorState extends State<QuickFlashcardCreator> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  final _hintController = TextEditingController();

  String? _selectedSubjectId;
  String _selectedDifficulty = 'medium';
  List<Subject> _subjects = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.subjectId;
    _loadSubjects();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  Future<void> _loadSubjects() async {
    try {
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user != null) {
        await studyProvider.fetchSubjects(userId: authProvider.user!.id);
        setState(() {
          _subjects = List<Subject>.from(studyProvider.subjects);
        });
      }
    } catch (e) {
      Logger.error('Error loading subjects: $e');
    }
  }

  Future<void> _createFlashcard() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjectId == null) {
      _showErrorSnackBar('Please select a subject');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user == null) return;

      final result = await studyProvider.createFlashcard(
        front: _questionController.text.trim(),
        back: _answerController.text.trim(),
        topic: 'Quick Create',
        subject: _selectedSubjectId!,
        tags: [],
      );

      if (result.isError) {
        _showErrorSnackBar(result.errorMessage!);
        return;
      }

      _showSuccessSnackBar('Flashcard created successfully!');

      // Clear form
      _questionController.clear();
      _answerController.clear();
      _hintController.clear();

      widget.onFlashcardCreated?.call();

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      Logger.error('Error creating flashcard: $e');
      _showErrorSnackBar('Failed to create flashcard');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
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
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Title
          Text(
            'Create Flashcard',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),

          const SizedBox(height: 24),

          // Form
          Form(
            key: _formKey,
            child: Column(
              children: [
                // Subject selection
                DropdownButtonFormField<String>(
                  initialValue: _selectedSubjectId,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.subject),
                  ),
                  items: _subjects.map((subject) {
                    return DropdownMenuItem(
                      value: subject.id,
                      child: Text(subject.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedSubjectId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a subject';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Question field
                TextFormField(
                  controller: _questionController,
                  decoration: const InputDecoration(
                    labelText: 'Question',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.help_outline),
                    hintText: 'Enter your question here...',
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a question';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Answer field
                TextFormField(
                  controller: _answerController,
                  decoration: const InputDecoration(
                    labelText: 'Answer',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lightbulb_outline),
                    hintText: 'Enter the answer here...',
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an answer';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Hint field (optional)
                TextFormField(
                  controller: _hintController,
                  decoration: const InputDecoration(
                    labelText: 'Hint (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lightbulb),
                    hintText: 'Enter a hint to help remember...',
                  ),
                  maxLines: 2,
                ),

                const SizedBox(height: 16),

                // Difficulty selection
                DropdownButtonFormField<String>(
                  initialValue: _selectedDifficulty,
                  decoration: const InputDecoration(
                    labelText: 'Difficulty',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.speed),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'easy',
                      child: Row(
                        children: [
                          Icon(Icons.sentiment_very_satisfied,
                              color: Colors.green),
                          SizedBox(width: 8),
                          Text('Easy'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'medium',
                      child: Row(
                        children: [
                          Icon(Icons.sentiment_neutral, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Medium'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'hard',
                      child: Row(
                        children: [
                          Icon(Icons.sentiment_very_dissatisfied,
                              color: Colors.red),
                          SizedBox(width: 8),
                          Text('Hard'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedDifficulty = value!;
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createFlashcard,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
