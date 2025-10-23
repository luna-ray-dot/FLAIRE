import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exam_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../models/exam.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';

class ExamCreationScreen extends StatefulWidget {
  const ExamCreationScreen({super.key});

  @override
  State<ExamCreationScreen> createState() => _ExamCreationScreenState();
}

class _ExamCreationScreenState extends State<ExamCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedSubject = '';
  int _durationMinutes = 60;
  int _questionCount = 10;
  String _difficulty = 'medium';
  bool _isProctored = false;
  bool _isPublic = true;
  bool _isLoading = false;
  final List<String> _selectedTopics = [];
  final Map<String, int> _difficultyDistribution = {
    'easy': 3,
    'medium': 4,
    'hard': 3
  };

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
    'Geography',
    'Computer Science',
    'Economics',
    'Psychology',
  ];

  final List<String> _difficulties = ['easy', 'medium', 'hard'];
  final List<int> _durations = [30, 60, 90, 120, 180];
  final List<int> _questionCounts = [5, 10, 15, 20, 25, 30];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Create Exam',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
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
              onPressed: _createExam,
              child: const Text('Create'),
            ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Basic Information
                AnimatedListCard(
                  index: 0,
                  child: _buildBasicInfoSection(),
                ),

                const SizedBox(height: 16),

                // Exam Settings
                AnimatedListCard(
                  index: 1,
                  child: _buildExamSettingsSection(),
                ),

                const SizedBox(height: 16),

                // Advanced Options
                AnimatedListCard(
                  index: 2,
                  child: _buildAdvancedOptionsSection(),
                ),

                const SizedBox(height: 24),

                // Preview Section
                if (_titleController.text.isNotEmpty)
                  AnimatedListCard(
                    index: 3,
                    child: _buildPreviewSection(),
                  )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: 0.3, end: 0, duration: 600.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Basic Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Exam Title',
                hintText: 'Enter exam title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter exam title';
                }
                return null;
              },
              onChanged: (value) => setState(() {}),
            ),

            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'Enter exam description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),

            const SizedBox(height: 16),

            // Subject
            DropdownButtonFormField<String>(
              initialValue: _selectedSubject.isEmpty ? null : _selectedSubject,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.subject),
              ),
              items: _subjects.map((subject) {
                return DropdownMenuItem(
                  value: subject,
                  child: Text(subject),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedSubject = value ?? '';
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a subject';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamSettingsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exam Settings',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Duration
            Text(
              'Duration: $_durationMinutes minutes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Slider(
              value: _durationMinutes.toDouble(),
              min: 15,
              max: 300,
              divisions: 19,
              onChanged: (value) {
                setState(() {
                  _durationMinutes = value.round();
                });
              },
            ),
            // Quick presets for duration (uses _durations list)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _durations.map((mins) {
                final selected = _durationMinutes == mins;
                return ChoiceChip(
                  label: Text('${mins}m'),
                  selected: selected,
                  onSelected: (_) => setState(() => _durationMinutes = mins),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Question Count
            Text(
              'Number of Questions: $_questionCount',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Slider(
              value: _questionCount.toDouble(),
              min: 5,
              max: 50,
              divisions: 9,
              onChanged: (value) {
                setState(() {
                  _questionCount = value.round();
                });
              },
            ),
            // Quick presets for question count (uses _questionCounts list)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _questionCounts.map((count) {
                final selected = _questionCount == count;
                return ChoiceChip(
                  label: Text('$count'),
                  selected: selected,
                  onSelected: (_) => setState(() => _questionCount = count),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Difficulty
            Text(
              'Difficulty Level',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _difficulties.map((difficulty) {
                final isSelected = _difficulty == difficulty;
                return FilterChip(
                  label: Text(difficulty.toUpperCase()),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _difficulty = difficulty;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedOptionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advanced Options',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Proctored Exam
            SwitchListTile(
              title: const Text('Proctored Exam'),
              subtitle: const Text('Enable AI monitoring during exam'),
              value: _isProctored,
              onChanged: (value) {
                setState(() {
                  _isProctored = value;
                });
              },
              secondary: const Icon(Icons.security),
            ),

            // Public Exam
            SwitchListTile(
              title: const Text('Public Exam'),
              subtitle: const Text('Allow other students to take this exam'),
              value: _isPublic,
              onChanged: (value) {
                setState(() {
                  _isPublic = value;
                });
              },
              secondary: const Icon(Icons.public),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exam Preview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildPreviewItem('Title', _titleController.text),
            _buildPreviewItem('Subject', _selectedSubject),
            _buildPreviewItem('Duration', '$_durationMinutes minutes'),
            _buildPreviewItem('Questions', '$_questionCount questions'),
            _buildPreviewItem('Difficulty', _difficulty.toUpperCase()),
            _buildPreviewItem('Proctored', _isProctored ? 'Yes' : 'No'),
            _buildPreviewItem('Public', _isPublic ? 'Yes' : 'No'),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _createExam() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final examProvider = Provider.of<ExamProvider>(context, listen: false);

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      // Create exam object
      final exam = Exam(
        id: '', // Will be generated by Firestore
        userId: authProvider.user!.id,
        title: _titleController.text,
        subject: _selectedSubject,
        totalPoints: _questionCount * 10, // 10 points per question
        timeLimit: _durationMinutes,
        questions: [], // Will be generated by AI
        topics: _selectedTopics,
        difficultyDistribution: _difficultyDistribution,
        instructions: _descriptionController.text,
        passingScore: (_questionCount * 10 * 0.6).round(), // 60% passing score
        status: 'draft',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create exam in Firestore
      final examId = await examProvider.createExam(exam);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Exam created successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate back
        Navigator.of(context).pop(examId);
      }
    } catch (e) {
      Logger.error('Error creating exam: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating exam: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
