// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/adaptive_learning_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/loading/app_loading_screen.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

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

  final List<String> _difficulties = [
    'beginner',
    'intermediate',
    'advanced',
  ];

  @override
  void initState() {
    super.initState();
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
    return Scaffold(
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
      body: Consumer<AdaptiveLearningProvider>(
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
                    style: ResponsiveTypography.headline3(context).copyWith(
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
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _removeLearningObjective(index),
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
                          onFieldSubmitted: (_) => _addLearningObjective(),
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side:
                                const BorderSide(color: AppTheme.primaryColor),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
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

  void _createCourse(AdaptiveLearningProvider provider, String userId) {
    // For now, create a mock course since we don't have document upload
    final courseData = {
      'title': _titleController.text,
      'description': _descriptionController.text,
      'estimatedHours': int.parse(_estimatedHoursController.text),
      'difficulty': _selectedDifficulty,
      'learningObjectives': _learningObjectives,
      'prerequisites': _prerequisites,
      'chapters': [], // Empty for now
    };

    // Create a mock course object
    final mockCourse = _createMockCourse(courseData, userId);

    // Add to provider (this would normally be saved to Firestore)
    provider.courses.add(mockCourse);
    provider.refresh();

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('Course "${_titleController.text}" created successfully!'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _updateCourse(AdaptiveLearningProvider provider, String userId) {
    final courseIndex =
        provider.courses.indexWhere((c) => c.id == widget.course.id);
    if (courseIndex != -1) {
      // Update the course in the list
      final updatedCourse = _createMockCourse({
        'title': _titleController.text,
        'description': _descriptionController.text,
        'estimatedHours': int.parse(_estimatedHoursController.text),
        'difficulty': _selectedDifficulty,
        'learningObjectives': _learningObjectives,
        'prerequisites': _prerequisites,
        'chapters': widget.course.chapters, // Keep existing chapters
      }, userId, widget.course.id);

      provider.courses[courseIndex] = updatedCourse;
      provider.refresh();

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Course "${_titleController.text}" updated successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }

  dynamic _createMockCourse(Map<String, dynamic> data, String userId,
      [String? id]) {
    // Create a mock course object that matches the Course model structure
    return {
      'id': id ?? 'course_${DateTime.now().millisecondsSinceEpoch}',
      'userId': userId,
      'title': data['title'],
      'description': data['description'],
      'estimatedHours': data['estimatedHours'],
      'difficulty': data['difficulty'],
      'chapters': data['chapters'],
      'learningObjectives': data['learningObjectives'],
      'prerequisites': data['prerequisites'],
      'sourceFile': null,
      'createdAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    };
  }

  void _deleteCourse() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content:
            Text('Are you sure you want to delete "${widget.course.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close screen
              context
                  .read<AdaptiveLearningProvider>()
                  .deleteCourse(widget.course.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Course "${widget.course.title}" deleted'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
