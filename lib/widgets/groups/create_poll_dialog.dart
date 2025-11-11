import 'package:flutter/material.dart';
import '../../services/group_poll_service.dart';
import '../../config/responsive_typography.dart';
import 'package:intl/intl.dart';

/// Dialog to create a new poll
class CreatePollDialog extends StatefulWidget {
  final String groupId;
  final String userId;
  final String userName;

  const CreatePollDialog({
    super.key,
    required this.groupId,
    required this.userId,
    required this.userName,
  });

  @override
  State<CreatePollDialog> createState() => _CreatePollDialogState();
}

class _CreatePollDialogState extends State<CreatePollDialog> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];
  final GroupPollService _pollService = GroupPollService();

  bool _allowMultipleVotes = false;
  bool _isAnonymous = false;
  DateTime? _expiresAt;
  bool _isCreating = false;

  @override
  void dispose() {
    _questionController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length < 10) {
      setState(() {
        _optionControllers.add(TextEditingController());
      });
    }
  }

  void _removeOption(int index) {
    if (_optionControllers.length > 2) {
      setState(() {
        _optionControllers[index].dispose();
        _optionControllers.removeAt(index);
      });
    }
  }

  Future<void> _selectExpirationDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (date == null) return;

    if (mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          now.add(const Duration(hours: 1)),
        ),
      );

      if (time != null) {
        setState(() {
          _expiresAt = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _createPoll() async {
    if (!_formKey.currentState!.validate()) return;

    final optionTexts = _optionControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (optionTexts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least 2 options'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final poll = await _pollService.createPoll(
        groupId: widget.groupId,
        question: _questionController.text.trim(),
        optionTexts: optionTexts,
        createdBy: widget.userId,
        createdByName: widget.userName,
        expiresAt: _expiresAt,
        allowMultipleVotes: _allowMultipleVotes,
        isAnonymous: _isAnonymous,
      );

      if (mounted) {
        Navigator.pop(context, poll);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Poll created!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Icon(
                        Icons.poll,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Create Poll',
                          style: ResponsiveTypography.headline3(context),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Question
                  TextFormField(
                    controller: _questionController,
                    decoration: const InputDecoration(
                      labelText: 'Question',
                      hintText: 'What would you like to ask?',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 200,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a question';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Options
                  Text(
                    'Options',
                    style: ResponsiveTypography.title1(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  ..._optionControllers.asMap().entries.map((entry) {
                    final index = entry.key;
                    final controller = entry.value;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: controller,
                              decoration: InputDecoration(
                                labelText: 'Option ${index + 1}',
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              maxLength: 100,
                              validator: (value) {
                                if (index < 2 &&
                                    (value == null || value.trim().isEmpty)) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                          if (_optionControllers.length > 2)
                            IconButton(
                              onPressed: () => _removeOption(index),
                              icon: const Icon(Icons.remove_circle_outline),
                              color: Colors.red,
                            ),
                        ],
                      ),
                    );
                  }),

                  // Add option button
                  if (_optionControllers.length < 10)
                    TextButton.icon(
                      onPressed: _addOption,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Option'),
                    ),

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Settings
                  Text(
                    'Settings',
                    style: ResponsiveTypography.title1(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Multiple votes
                  CheckboxListTile(
                    value: _allowMultipleVotes,
                    onChanged: (value) {
                      setState(() => _allowMultipleVotes = value ?? false);
                    },
                    title: const Text('Allow multiple votes'),
                    subtitle:
                        const Text('Users can select more than one option'),
                    contentPadding: EdgeInsets.zero,
                  ),

                  // Anonymous voting
                  CheckboxListTile(
                    value: _isAnonymous,
                    onChanged: (value) {
                      setState(() => _isAnonymous = value ?? false);
                    },
                    title: const Text('Anonymous voting'),
                    subtitle: const Text('Hide who voted for each option'),
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: 8),

                  // Expiration date
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Expiration date'),
                    subtitle: Text(
                      _expiresAt == null
                          ? 'No expiration'
                          : DateFormat('MMM d, y • HH:mm').format(_expiresAt!),
                    ),
                    trailing: _expiresAt == null
                        ? const Icon(Icons.chevron_right)
                        : IconButton(
                            onPressed: () {
                              setState(() => _expiresAt = null);
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    onTap: _selectExpirationDate,
                  ),

                  const SizedBox(height: 24),

                  // Create button
                  ElevatedButton(
                    onPressed: _isCreating ? null : _createPoll,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: _isCreating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Poll'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
