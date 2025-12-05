import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/journal_service.dart';
import '../../models/journal_entry.dart';
import '../../theme/app_theme.dart';

/// Journal editor screen for creating/editing study diary entries
class JournalEditorScreen extends StatefulWidget {
  final JournalEntry? entry; // null = new entry, otherwise edit

  const JournalEditorScreen({super.key, this.entry});

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  String _selectedMood = 'neutral';
  List<String> _tags = [];
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  String _lastSavedTitle = '';
  String _lastSavedContent = '';
  String _lastSavedMood = 'neutral';

  final List<Map<String, dynamic>> _moods = [
    {
      'value': 'happy',
      'icon': Icons.sentiment_very_satisfied,
      'label': 'Happy'
    },
    {'value': 'motivated', 'icon': Icons.rocket_launch, 'label': 'Motivated'},
    {'value': 'neutral', 'icon': Icons.sentiment_neutral, 'label': 'Neutral'},
    {
      'value': 'stressed',
      'icon': Icons.sentiment_dissatisfied,
      'label': 'Stressed'
    },
    {'value': 'tired', 'icon': Icons.bedtime, 'label': 'Tired'},
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _contentController =
        TextEditingController(text: widget.entry?.content ?? '');
    _selectedMood = widget.entry?.mood ?? 'neutral';
    _tags = List.from(widget.entry?.tags ?? []);

    // Store initial values for change detection
    _lastSavedTitle = widget.entry?.title ?? '';
    _lastSavedContent = widget.entry?.content ?? '';
    _lastSavedMood = widget.entry?.mood ?? 'neutral';

    // Add listeners to detect changes
    _titleController.addListener(_checkForChanges);
    _contentController.addListener(_checkForChanges);
  }

  @override
  void dispose() {
    _titleController.removeListener(_checkForChanges);
    _contentController.removeListener(_checkForChanges);
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _checkForChanges() {
    final hasChanges = _titleController.text.trim() != _lastSavedTitle ||
        _contentController.text.trim() != _lastSavedContent ||
        _selectedMood != _lastSavedMood;

    if (hasChanges != _hasUnsavedChanges) {
      setState(() => _hasUnsavedChanges = hasChanges);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;

    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Unsaved Changes'),
        content: const Text(
          'You have unsaved changes. Do you want to discard them?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    return shouldPop ?? false;
  }

  Future<void> _saveEntry() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write something')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final journalService = context.read<JournalService>();

      if (widget.entry == null) {
        // Create new entry
        await journalService.createEntry(
          userId: authProvider.user!.id,
          title: title.isEmpty ? 'Untitled Entry' : title,
          content: content,
          mood: _selectedMood,
          tags: _tags,
        );

        if (mounted) {
          // Update last saved values
          _lastSavedTitle = title.isEmpty ? 'Untitled Entry' : title;
          _lastSavedContent = content;
          _lastSavedMood = _selectedMood;
          setState(() => _hasUnsavedChanges = false);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Entry saved successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          // DON'T pop - stay in editor
        }
      } else {
        // Update existing entry
        await journalService.updateEntry(
          widget.entry!.id,
          title: title,
          content: content,
          mood: _selectedMood,
          tags: _tags,
        );

        if (mounted) {
          // Update last saved values
          _lastSavedTitle = title;
          _lastSavedContent = content;
          _lastSavedMood = _selectedMood;
          setState(() => _hasUnsavedChanges = false);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Entry updated successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          // DON'T pop - stay in editor
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving entry: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteEntry() async {
    if (widget.entry == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Are you sure you want to delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await context.read<JournalService>().deleteEntry(widget.entry!.id);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Entry deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting entry: $e')),
          );
        }
      }
    }
  }

  Future<void> _togglePin() async {
    if (widget.entry == null) return;

    try {
      await context.read<JournalService>().togglePin(widget.entry!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                widget.entry!.isPinned ? 'Entry unpinned' : 'Entry pinned'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header
                _buildHeader(),

                // Mood selector
                _buildMoodSelector(),

                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Title input
                        _buildTitleInput(),
                        const SizedBox(height: 16),

                        // Content input
                        _buildContentInput(),
                        const SizedBox(height: 16),

                        // Metadata
                        _buildMetadata(),
                      ],
                    ),
                  ),
                ),

                // Save button (only show if has changes)
                if (_hasUnsavedChanges || _isSaving) _buildSaveButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () async {
              if (_hasUnsavedChanges) {
                final shouldPop = await _onWillPop();
                if (shouldPop && mounted) {
                  Navigator.pop(context);
                }
              } else {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTheme.gradientText(
                  widget.entry == null ? 'New Entry' : 'Edit Entry',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_hasUnsavedChanges)
                  Text(
                    'Unsaved changes',
                    style: TextStyle(
                      color: Colors.amber.shade300,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.entry != null) ...[
            IconButton(
              onPressed: _togglePin,
              icon: Icon(
                widget.entry!.isPinned
                    ? Icons.push_pin
                    : Icons.push_pin_outlined,
                color: widget.entry!.isPinned ? Colors.amber : Colors.white,
              ),
              tooltip: widget.entry!.isPinned ? 'Unpin' : 'Pin',
            ),
            IconButton(
              onPressed: _deleteEntry,
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              tooltip: 'Delete',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMoodSelector() {
    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _moods.length,
        itemBuilder: (context, index) {
          final mood = _moods[index];
          final isSelected = _selectedMood == mood['value'];

          return GestureDetector(
            onTap: () {
              setState(() => _selectedMood = mood['value'] as String);
              _checkForChanges(); // Trigger change detection
            },
            child: Container(
              width: 70,
              margin: const EdgeInsets.only(right: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.2),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          mood['icon'] as IconData,
                          color: Colors.white,
                          size: 32,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          mood['label'] as String,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTitleInput() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: TextField(
            controller: _titleController,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: 'Entry Title (optional)',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 20,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContentInput() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: TextField(
            controller: _contentController,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.5,
            ),
            maxLines: null,
            minLines: 10,
            decoration: InputDecoration(
              hintText:
                  'Write your thoughts, reflections, or study notes here...\n\n📝 What did you learn today?\n💡 Any insights or realizations?\n🎯 Goals for tomorrow?',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 16,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetadata() {
    final wordCount =
        _contentController.text.trim().split(RegExp(r'\s+')).length;

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today,
                      size: 16, color: Colors.white.withValues(alpha: 0.8)),
                  const SizedBox(width: 8),
                  Text(
                    widget.entry == null
                        ? DateFormat('MMM dd, yyyy HH:mm')
                            .format(DateTime.now())
                        : 'Created: ${DateFormat('MMM dd, yyyy HH:mm').format(widget.entry!.createdAt)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.text_fields,
                      size: 16, color: Colors.white.withValues(alpha: 0.8)),
                  const SizedBox(width: 8),
                  Text(
                    '$wordCount words',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (widget.entry != null &&
                  widget.entry!.updatedAt != widget.entry!.createdAt) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.update,
                        size: 16, color: Colors.white.withValues(alpha: 0.8)),
                    const SizedBox(width: 8),
                    Text(
                      'Updated: ${DateFormat('MMM dd, yyyy HH:mm').format(widget.entry!.updatedAt)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isSaving ? null : _saveEntry,
          style: ElevatedButton.styleFrom(
            backgroundColor: _hasUnsavedChanges
                ? Colors.green.withValues(alpha: 0.8)
                : Colors.white.withValues(alpha: 0.3),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: _hasUnsavedChanges ? 4 : 0,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                        widget.entry == null ? Icons.save : Icons.check_circle),
                    const SizedBox(width: 8),
                    Text(
                      _isSaving
                          ? 'Saving...'
                          : (widget.entry == null
                              ? 'Save Entry'
                              : 'Save Changes'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
