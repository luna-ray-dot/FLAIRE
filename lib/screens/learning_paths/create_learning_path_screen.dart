// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_paths_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class CreateLearningPathScreen extends StatefulWidget {
  const CreateLearningPathScreen({super.key});

  @override
  State<CreateLearningPathScreen> createState() =>
      _CreateLearningPathScreenState();
}

class _CreateLearningPathScreenState extends State<CreateLearningPathScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedSubject = 'Mathematics';
  String _selectedLevel = 'Beginner';
  int _estimatedDuration = 30; // days
  bool _isPublic = true;
  bool _isLoading = false;

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
    'English',
    'History',
    'Geography',
    'Economics',
    'Psychology',
  ];

  final List<String> _levels = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Create Learning Path',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: AppTheme.primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Frosted info banner (uses dart:ui ImageFilter.blur)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Text(
                      'Track your progress and explore features.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _buildHeader(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildBasicInfoSection(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildSubjectSection(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildLevelSection(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildDurationSection(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildVisibilitySection(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Create Your Learning Path',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Design a structured learning journey for your chosen subject',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildBasicInfoSection() {
    return Column(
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
            labelText: 'Learning Path Title',
            hintText: 'e.g., Complete Calculus Course',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.title),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a title';
            }
            if (value.trim().length < 5) {
              return 'Title must be at least 5 characters';
            }
            return null;
          },
        ),
        const SizedBox(height: AppTheme.spacingM),
        TextFormField(
          controller: _descriptionController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Description',
            hintText: 'Describe what students will learn in this path...',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.description),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a description';
            }
            if (value.trim().length < 20) {
              return 'Description must be at least 20 characters';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSubjectSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subject',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        DropdownButtonFormField<String>(
          initialValue: _selectedSubject,
          decoration: const InputDecoration(
            labelText: 'Choose Subject',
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
              _selectedSubject = value!;
            });
          },
        ),
      ],
    );
  }

  Widget _buildLevelSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Difficulty Level',
          style: ResponsiveTypography.headline2(context)
              .copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTheme.spacingM),
        DropdownButtonFormField<String>(
          initialValue: _selectedLevel,
          decoration: const InputDecoration(
            labelText: 'Choose Level',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.trending_up),
          ),
          items: _levels.map((level) {
            return DropdownMenuItem(
              value: level,
              child: Text(level),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedLevel = value!;
            });
          },
        ),
      ],
    );
  }

  Widget _buildDurationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimated Duration',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _estimatedDuration.toDouble(),
                min: 7,
                max: 365,
                divisions: 50,
                label: '$_estimatedDuration days',
                onChanged: (value) {
                  setState(() {
                    _estimatedDuration = value.round();
                  });
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingM,
                vertical: AppTheme.spacingS,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Text(
                '$_estimatedDuration days',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVisibilitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Visibility',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        SwitchListTile(
          title: const Text('Make Public'),
          subtitle: const Text(
              'Allow other students to discover and join this learning path'),
          value: _isPublic,
          onChanged: (value) {
            setState(() {
              _isPublic = value;
            });
          },
          activeThumbColor: AppTheme.primaryColor,
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        LoadingButton(
          onPressed: _isLoading ? null : _createLearningPath,
          isLoading: _isLoading,
          text: 'Create Learning Path',
          backgroundColor: AppTheme.primaryColor,
          fullWidth: true,
        ),
        const SizedBox(height: AppTheme.spacingM),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryColor,
            side: const BorderSide(color: AppTheme.primaryColor),
            minimumSize: const Size(double.infinity, 48),
          ),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _createLearningPath() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final learningPathProvider = context.read<LearningPathsProvider>();
      final authProvider = context.read<AuthProvider>();

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      await learningPathProvider.createLearningPath(
        userId: authProvider.user!.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        subject: _selectedSubject,
        duration: _estimatedDuration,
        level: _selectedLevel,
        tags: const [],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Learning path created successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating learning path: $e'),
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
}
