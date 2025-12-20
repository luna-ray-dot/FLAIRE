// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../theme/app_theme.dart';
import '../../providers/adaptive_learning_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/loading/app_loading_screen.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../services/adaptive_learning_service.dart';
import '../../config/environment_config.dart';
import '../../utils/logger.dart';
import '../../widgets/common/app_background.dart';

class CreateCourseScreen extends StatefulWidget {
  // For editing existing course

  const CreateCourseScreen({super.key, this.course});
  final dynamic course;

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _estimatedHoursController = TextEditingController();
  final _prerequisitesController = TextEditingController();
  final _learningObjectivesController = TextEditingController();

  String _selectedDifficulty = 'beginner';
  List<String> _learningObjectives = [];
  List<String> _prerequisites = [];
  bool _isLoading = false;
  late AdaptiveLearningService _adaptiveLearningService;

  final List<String> _difficulties = [
    'beginner',
    'intermediate',
    'advanced',
  ];

  @override
  void initState() {
    super.initState();
    _adaptiveLearningService = AdaptiveLearningService(
      apiKey: EnvironmentConfig.openAIApiKey,
    );
    if (widget.course != null) {
      _populateForm();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _estimatedHoursController.dispose();
    _prerequisitesController.dispose();
    _learningObjectivesController.dispose();
    super.dispose();
  }

  void _populateForm() {
    final course = widget.course;
    _titleController.text = course.title;
    _descriptionController.text = course.description;
    _estimatedHoursController.text = course.estimatedHours.toString();
    _selectedDifficulty = course.difficulty;
    _learningObjectives = List<String>.from(course.learningObjectives);
    _prerequisites = List<String>.from(course.prerequisites);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          appBar: AppBar(
            title: Text(
              widget.course != null ? 'Edit Course' : 'Create Course',
              style: glassTextStyle(
                Theme.of(context).textTheme.titleLarge!,
                color: Colors.white,
              ),
            ),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            backgroundColor: AppTheme.primaryColor,
            actions: [
              if (widget.course != null)
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: _deleteCourse,
                ),
            ],
          ),
          body: AppBackground(
            child: Consumer<AdaptiveLearningProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const AppLoadingScreen(
                      message: 'Preparing course editor...');
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Course Title
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Course Title',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.title),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a course title';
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
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.description),
                          ),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a description';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Difficulty and Estimated Hours
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedDifficulty,
                                decoration: const InputDecoration(
                                  labelText: 'Difficulty',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.trending_up),
                                ),
                                items: _difficulties.map((difficulty) {
                                  return DropdownMenuItem(
                                    value: difficulty,
                                    child: Text(difficulty.toUpperCase()),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedDifficulty = value!;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _estimatedHoursController,
                                decoration: const InputDecoration(
                                  labelText: 'Estimated Hours',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.schedule),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Required';
                                  }
                                  if (int.tryParse(value) == null ||
                                      int.parse(value) <= 0) {
                                    return 'Invalid hours';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Learning Objectives
                        Text(
                          'Learning Objectives',
                          style:
                              ResponsiveTypography.headline3(context).copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_learningObjectives.isNotEmpty)
                          ..._learningObjectives.asMap().entries.map((entry) {
                            final index = entry.key;
                            final objective = entry.value;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${index + 1}. $objective',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () =>
                                        _removeLearningObjective(index),
                                  ),
                                ],
                              ),
                            );
                          }),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _learningObjectivesController,
                                decoration: const InputDecoration(
                                  labelText: 'Add Learning Objective',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.add),
                                ),
                                onFieldSubmitted: (_) =>
                                    _addLearningObjective(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _addLearningObjective,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor),
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Prerequisites
                        Text(
                          'Prerequisites',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        if (_prerequisites.isNotEmpty)
                          ..._prerequisites.asMap().entries.map((entry) {
                            final index = entry.key;
                            final prerequisite = entry.value;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• $prerequisite',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () => _removePrerequisite(index),
                                  ),
                                ],
                              ),
                            );
                          }),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _prerequisitesController,
                                decoration: const InputDecoration(
                                  labelText: 'Add Prerequisite',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.add),
                                ),
                                onFieldSubmitted: (_) => _addPrerequisite(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _addPrerequisite,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor),
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  side: const BorderSide(
                                      color: AppTheme.primaryColor),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _saveCourse,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: Text(widget.course != null
                                    ? 'Update Course'
                                    : 'Create Course'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Loading overlay
        if (_isLoading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Processing...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _addLearningObjective() {
    final objective = _learningObjectivesController.text.trim();
    if (objective.isNotEmpty) {
      setState(() {
        _learningObjectives.add(objective);
        _learningObjectivesController.clear();
      });
    }
  }

  void _removeLearningObjective(int index) {
    setState(() {
      _learningObjectives.removeAt(index);
    });
  }

  void _addPrerequisite() {
    final prerequisite = _prerequisitesController.text.trim();
    if (prerequisite.isNotEmpty) {
      setState(() {
        _prerequisites.add(prerequisite);
        _prerequisitesController.clear();
      });
    }
  }

  void _removePrerequisite(int index) {
    setState(() {
      _prerequisites.removeAt(index);
    });
  }

  void _saveCourse() {
    if (_formKey.currentState!.validate()) {
      final provider = context.read<AdaptiveLearningProvider>();
      final authProvider = context.read<AuthProvider>();

      // Get actual user ID from auth provider
      if (authProvider.user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to create a course'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final userId = authProvider.user!.id;

      if (widget.course != null) {
        // Update existing course
        _updateCourse(provider, userId);
      } else {
        // Create new course
        _createCourse(provider, userId);
      }
    }
  }

  /// **PRODUCTION IMPLEMENTATION**: Create course with real Firestore
  /// Replaces the previous _createMockCourse implementation
  Future<void> _createCourse(
      AdaptiveLearningProvider provider, String userId) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to create courses');
      }

      Logger.info('🚀 Creating course in Firestore...');

      // Create course in Firestore using production service
      final course = await _adaptiveLearningService.createCourseManually(
        userId: user.uid,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        estimatedHours: int.parse(_estimatedHoursController.text),
        difficulty: _selectedDifficulty,
        learningObjectives: _learningObjectives,
        prerequisites: _prerequisites,
      );

      Logger.info('✅ Course created successfully: ${course.id}');

      // Update provider with new course
      await provider.loadCourses(user.uid);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Course "${course.title}" created successfully!'),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to create course', null, e, stackTrace);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create course: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// **PRODUCTION IMPLEMENTATION**: Update course in Firestore
  /// Replaces the previous mock update implementation
  Future<void> _updateCourse(
      AdaptiveLearningProvider provider, String userId) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = false);

    try {
      Logger.info('🔄 Updating course in Firestore: ${widget.course.id}');

      // Update course in Firestore
      final updatedCourse = await _adaptiveLearningService.updateCourse(
        courseId: widget.course.id,
        userId: userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        estimatedHours: int.parse(_estimatedHoursController.text),
        difficulty: _selectedDifficulty,
        learningObjectives: _learningObjectives,
        prerequisites: _prerequisites,
        chapters: widget.course.chapters ?? [],
      );

      Logger.info('✅ Course updated successfully: ${updatedCourse.id}');

      // Refresh provider
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await provider.loadCourses(user.uid);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Course "${updatedCourse.title}" updated successfully!'),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to update course', null, e, stackTrace);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update course: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// **PRODUCTION IMPLEMENTATION**: Delete course from Firestore
  Future<void> _deleteCourse() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content:
            Text('Are you sure you want to delete "${widget.course.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);

      try {
        await _adaptiveLearningService.deleteCourse(widget.course.id);

        if (mounted) {
          Navigator.pop(context); // Close screen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Course "${widget.course.title}" deleted'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      } catch (e) {
        Logger.error('Failed to delete course', null, e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete course: ${e.toString()}'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }
}
