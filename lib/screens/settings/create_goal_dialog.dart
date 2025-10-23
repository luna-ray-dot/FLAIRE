import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/study_goals_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/study_goal.dart';
import '../../widgets/animations/animated_button.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';

class CreateGoalDialog extends StatefulWidget {
  const CreateGoalDialog({super.key, this.goal});
  final StudyGoal? goal;

  @override
  State<CreateGoalDialog> createState() => _CreateGoalDialogState();
}

class _CreateGoalDialogState extends State<CreateGoalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetValueController = TextEditingController();

  GoalCategory _selectedCategory = GoalCategory.studyTime;
  GoalType _selectedType = GoalType.daily;
  String _selectedUnit = 'minutes';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.goal != null) {
      _initializeWithGoal(widget.goal!);
    }
  }

  void _initializeWithGoal(StudyGoal goal) {
    _titleController.text = goal.title;
    _descriptionController.text = goal.description;
    _targetValueController.text = goal.targetValue.toString();
    _selectedCategory = goal.category;
    _selectedType = goal.type;
    _selectedUnit = goal.unit;
    _startDate = goal.startDate;
    _endDate = goal.endDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetValueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Text(
                  widget.goal != null ? 'Edit Goal' : 'Create New Goal',
                  style: ResponsiveTypography.headline2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Goal Title',
                          hintText: 'e.g., Study 2 hours daily',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a goal title';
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
                          hintText: 'Describe your goal...',
                          border: OutlineInputBorder(),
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

                      // Category
                      Text(
                        'Category',
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: GoalCategory.values.map((category) {
                          return FilterChip(
                            label: Text(_getCategoryName(category)),
                            selected: _selectedCategory == category,
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = category;
                                _updateUnitForCategory();
                              });
                            },
                            avatar: Icon(
                              _getCategoryIcon(category),
                              size: 16,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      // Type
                      Text(
                        'Goal Type',
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: GoalType.values.map((type) {
                          return FilterChip(
                            label: Text(_getTypeName(type)),
                            selected: _selectedType == type,
                            onSelected: (selected) {
                              setState(() {
                                _selectedType = type;
                              });
                            },
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      // Target Value and Unit
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _targetValueController,
                              decoration: const InputDecoration(
                                labelText: 'Target Value',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                final num = int.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Must be > 0';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedUnit,
                              decoration: const InputDecoration(
                                labelText: 'Unit',
                                border: OutlineInputBorder(),
                              ),
                              items: _getAvailableUnits().map((unit) {
                                return DropdownMenuItem(
                                  value: unit,
                                  child: Text(unit),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedUnit = value!;
                                });
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Date Range
                      Text(
                        'Date Range',
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _selectStartDate,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Start Date',
                                      style:
                                          ResponsiveTypography.body2(context),
                                    ),
                                    Text(
                                      '${_startDate.day}/${_startDate.month}/${_startDate.year}',
                                      style:
                                          ResponsiveTypography.body1(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InkWell(
                              onTap: _selectEndDate,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'End Date',
                                      style:
                                          ResponsiveTypography.body2(context),
                                    ),
                                    Text(
                                      '${_endDate.day}/${_endDate.month}/${_endDate.year}',
                                      style:
                                          ResponsiveTypography.body1(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Preview
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .outline
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Goal Preview',
                              style:
                                  ResponsiveTypography.body1(context).copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _titleController.text.isEmpty
                                  ? 'Goal Title'
                                  : _titleController.text,
                              style:
                                  ResponsiveTypography.body1(context).copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _descriptionController.text.isEmpty
                                  ? 'Goal description...'
                                  : _descriptionController.text,
                              style: ResponsiveTypography.body2(context),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  _getCategoryIcon(_selectedCategory),
                                  size: 16,
                                  color: _getCategoryColor(_selectedCategory),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _getCategoryName(_selectedCategory),
                                  style: ResponsiveTypography.body2(context),
                                ),
                                const SizedBox(width: 16),
                                Text(
                                  '${_targetValueController.text} $_selectedUnit',
                                  style: ResponsiveTypography.body2(context)
                                      .copyWith(
                                    fontWeight: FontWeight.w600,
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
              ),
            ),

            const SizedBox(height: 24),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AnimatedButton(
                    text: widget.goal != null ? 'Update Goal' : 'Create Goal',
                    onPressed: _isLoading ? null : _saveGoal,
                    isLoading: _isLoading,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _updateUnitForCategory() {
    switch (_selectedCategory) {
      case GoalCategory.studyTime:
        _selectedUnit = 'minutes';
        break;
      case GoalCategory.flashcards:
        _selectedUnit = 'cards';
        break;
      case GoalCategory.battles:
        _selectedUnit = 'battles';
        break;
      case GoalCategory.subjects:
        _selectedUnit = 'subjects';
        break;
      case GoalCategory.streaks:
        _selectedUnit = 'days';
        break;
      case GoalCategory.custom:
        _selectedUnit = 'units';
        break;
    }
  }

  List<String> _getAvailableUnits() {
    switch (_selectedCategory) {
      case GoalCategory.studyTime:
        return ['minutes', 'hours'];
      case GoalCategory.flashcards:
        return ['cards', 'sets'];
      case GoalCategory.battles:
        return ['battles', 'wins'];
      case GoalCategory.subjects:
        return ['subjects', 'topics'];
      case GoalCategory.streaks:
        return ['days', 'weeks'];
      case GoalCategory.custom:
        return ['units', 'items', 'tasks'];
    }
  }

  Future<void> _selectStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _startDate = date;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 7));
        }
      });
    }
  }

  Future<void> _selectEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _endDate = date;
      });
    }
  }

  Future<void> _saveGoal() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final goalsProvider =
          Provider.of<StudyGoalsProvider>(context, listen: false);

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      final goal = StudyGoal(
        id: widget.goal?.id ?? '',
        userId: authProvider.user!.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        type: _selectedType,
        targetValue: int.parse(_targetValueController.text),
        currentValue: widget.goal?.currentValue ?? 0,
        // unit is derived from category in model extension
        startDate: _startDate,
        endDate: _endDate,
        status: widget.goal?.status ?? GoalStatus.active,
        createdAt: widget.goal?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.goal != null) {
        await goalsProvider.updateGoal(goal);
      } else {
        await goalsProvider.addGoal(goal);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.goal != null
                ? 'Goal updated successfully!'
                : 'Goal created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving goal: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving goal: ${e.toString()}'),
            backgroundColor: Colors.red,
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

  String _getCategoryName(GoalCategory category) {
    switch (category) {
      case GoalCategory.studyTime:
        return 'Study Time';
      case GoalCategory.flashcards:
        return 'Flashcards';
      case GoalCategory.battles:
        return 'Battles';
      case GoalCategory.subjects:
        return 'Subjects';
      case GoalCategory.streaks:
        return 'Streaks';
      case GoalCategory.custom:
        return 'Custom';
    }
  }

  IconData _getCategoryIcon(GoalCategory category) {
    switch (category) {
      case GoalCategory.studyTime:
        return Icons.schedule;
      case GoalCategory.flashcards:
        return Icons.quiz;
      case GoalCategory.battles:
        return Icons.sports_esports;
      case GoalCategory.subjects:
        return Icons.book;
      case GoalCategory.streaks:
        return Icons.local_fire_department;
      case GoalCategory.custom:
        return Icons.flag;
    }
  }

  String _getTypeName(GoalType type) {
    switch (type) {
      case GoalType.daily:
        return 'Daily';
      case GoalType.weekly:
        return 'Weekly';
      case GoalType.monthly:
        return 'Monthly';
      case GoalType.custom:
        return 'Custom';
    }
  }

  Color _getCategoryColor(GoalCategory category) {
    switch (category) {
      case GoalCategory.studyTime:
        return Colors.blue;
      case GoalCategory.flashcards:
        return Colors.green;
      case GoalCategory.battles:
        return Colors.orange;
      case GoalCategory.subjects:
        return Colors.purple;
      case GoalCategory.streaks:
        return Colors.red;
      case GoalCategory.custom:
        return Colors.teal;
    }
  }
}
