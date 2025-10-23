// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../services/enhanced_social_service.dart';
import '../../models/social_learning.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/glass_card.dart';

class CollaborativeNoteEditorScreen extends StatefulWidget {
  const CollaborativeNoteEditorScreen({
    super.key,
    this.note,
    this.subject,
    this.topic,
  });
  final CollaborativeNote? note;
  final String? subject;
  final String? topic;

  @override
  State<CollaborativeNoteEditorScreen> createState() =>
      _CollaborativeNoteEditorScreenState();
}

class _CollaborativeNoteEditorScreenState
    extends State<CollaborativeNoteEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _subjectController;
  late TextEditingController _topicController;

  bool _isLoading = false;
  bool _isPublic = false;
  bool _allowComments = true;
  bool _allowEditing = true;
  String _selectedCategory = 'general';
  List<String> _tags = [];
  List<String> _collaborators = [];
  String _newTag = '';
  String _newCollaborator = '';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
    _subjectController = TextEditingController(
        text: widget.note?.subject ?? widget.subject ?? '');
    _topicController =
        TextEditingController(text: widget.note?.topic ?? widget.topic ?? '');

    if (widget.note != null) {
      _isPublic = widget.note!.isPublic;
      _allowComments = widget.note!.allowComments;
      _allowEditing = widget.note!.allowEditing;
      _selectedCategory = widget.note!.category;
      _tags = List.from(widget.note!.tags);
      _collaborators = List.from(widget.note!.collaborators);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _subjectController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.note == null ? 'Create Note' : 'Edit Note',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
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
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            TextButton(
              onPressed: _saveNote,
              child: Text(
                'Save',
                style: glassTextStyle(
                  Theme.of(context).textTheme.bodyLarge!,
                  color: Colors.white,
                ),
              ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBasicInfo(),
                    const SizedBox(height: 24),
                    _buildContentEditor(),
                    const SizedBox(height: 24),
                    _buildCollaborationSettings(),
                    const SizedBox(height: 24),
                    _buildTagsSection(),
                    const SizedBox(height: 24),
                    _buildCollaboratorsSection(),
                    const SizedBox(height: 24),
                    _buildPreviewSection(),
                    const SizedBox(
                        height: 100), // Space for floating action button
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveNote,
        icon: const Icon(Icons.save),
        label: const Text('Save Note'),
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
            Text('Basic Information', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Note Title',
                hintText: 'Enter a descriptive title for your note',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subjectController,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      hintText: 'e.g., Mathematics, Science',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _topicController,
                    decoration: const InputDecoration(
                      labelText: 'Topic',
                      hintText: 'e.g., Calculus, Biology',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'general', child: Text('General')),
                DropdownMenuItem(
                    value: 'lecture_notes', child: Text('Lecture Notes')),
                DropdownMenuItem(
                    value: 'study_guide', child: Text('Study Guide')),
                DropdownMenuItem(value: 'summary', child: Text('Summary')),
                DropdownMenuItem(value: 'mind_map', child: Text('Mind Map')),
                DropdownMenuItem(
                    value: 'formula_sheet', child: Text('Formula Sheet')),
                DropdownMenuItem(
                    value: 'definitions', child: Text('Definitions')),
                DropdownMenuItem(value: 'examples', child: Text('Examples')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value ?? 'general';
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentEditor() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Content',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                _buildFormatButton(Icons.format_bold, 'Bold'),
                _buildFormatButton(Icons.format_italic, 'Italic'),
                _buildFormatButton(Icons.format_underlined, 'Underline'),
                _buildFormatButton(Icons.format_list_bulleted, 'Bullet List'),
                _buildFormatButton(Icons.format_list_numbered, 'Numbered List'),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText:
                      'Start writing your note here...\n\nYou can use markdown formatting:\n**Bold text**\n*Italic text*\n- Bullet points\n1. Numbered lists\n\n# Headers\n## Subheaders',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Colors.blue[600],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Use markdown formatting for better structure. Changes are saved automatically.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue[600],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatButton(IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        icon: Icon(icon),
        onPressed: () => _applyFormatting(tooltip),
        iconSize: 20,
      ),
    );
  }

  Widget _buildCollaborationSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Collaboration Settings', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Public Note'),
              subtitle: const Text('Allow others to view this note'),
              value: _isPublic,
              onChanged: (value) {
                setState(() {
                  _isPublic = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Allow Comments'),
              subtitle: const Text('Let others comment on this note'),
              value: _allowComments,
              onChanged: (value) {
                setState(() {
                  _allowComments = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Allow Editing'),
              subtitle: const Text('Let collaborators edit this note'),
              value: _allowEditing,
              onChanged: (value) {
                setState(() {
                  _allowEditing = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tags',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _tags
                  .map((tag) => Chip(
                        label: Text(tag),
                        onDeleted: () {
                          setState(() {
                            _tags.remove(tag);
                          });
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) {
                      _newTag = value;
                    },
                    decoration: const InputDecoration(
                      hintText: 'Add a tag',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addTag,
                  child: const Text('Add'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollaboratorsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Collaborators',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (_collaborators.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _collaborators
                    .map((collaborator) => Chip(
                          label: Text(collaborator),
                          onDeleted: () {
                            setState(() {
                              _collaborators.remove(collaborator);
                            });
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) {
                      _newCollaborator = value;
                    },
                    decoration: const InputDecoration(
                      hintText: 'Add collaborator by email or username',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCollaborator,
                  child: const Text('Add'),
                ),
              ],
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
                  Text(
                    _titleController.text.isEmpty
                        ? 'Untitled Note'
                        : _titleController.text,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (_subjectController.text.isNotEmpty ||
                      _topicController.text.isNotEmpty) ...[
                    Text(
                      '${_subjectController.text}${_subjectController.text.isNotEmpty && _topicController.text.isNotEmpty ? ' • ' : ''}${_topicController.text}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    _contentController.text.isEmpty
                        ? 'No content yet...'
                        : _contentController.text,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _applyFormatting(String format) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    if (selection.isValid && !selection.isCollapsed) {
      final selectedText = text.substring(selection.start, selection.end);
      String formattedText;

      switch (format) {
        case 'Bold':
          formattedText = '**$selectedText**';
          break;
        case 'Italic':
          formattedText = '*$selectedText*';
          break;
        case 'Underline':
          formattedText = '<u>$selectedText</u>';
          break;
        case 'Bullet List':
          formattedText = '- $selectedText';
          break;
        case 'Numbered List':
          formattedText = '1. $selectedText';
          break;
        default:
          formattedText = selectedText;
      }

      final newText =
          text.replaceRange(selection.start, selection.end, formattedText);
      _contentController.text = newText;
      _contentController.selection = TextSelection.collapsed(
        offset: selection.start + formattedText.length,
      );
    }
  }

  void _addTag() {
    if (_newTag.trim().isNotEmpty && !_tags.contains(_newTag.trim())) {
      setState(() {
        _tags.add(_newTag.trim());
        _newTag = '';
      });
    }
  }

  void _addCollaborator() {
    if (_newCollaborator.trim().isNotEmpty &&
        !_collaborators.contains(_newCollaborator.trim())) {
      setState(() {
        _collaborators.add(_newCollaborator.trim());
        _newCollaborator = '';
      });
    }
  }

  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title for your note')),
      );
      return;
    }

    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add some content to your note')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final service = context.read<EnhancedSocialService>();
      if (widget.note == null) {
        await service.createCollaborativeNote(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          subject: _subjectController.text.trim(),
          collaborators: _collaborators,
          isPublic: _isPublic,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note created successfully!')),
          );
        }
      } else {
        await service.updateCollaborativeNote(
          noteId: widget.note!.id,
          content: _contentController.text.trim(),
          comment: 'Edited via editor',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note updated successfully!')),
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pop(true); // Return true to refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save note: $e')),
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
