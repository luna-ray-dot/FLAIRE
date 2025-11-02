// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../providers/voice_notes_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/voice_note.dart';
import '../../widgets/voice_recorder_widget.dart';
import '../../widgets/loading/loading_widgets.dart';
import '../../widgets/loading/app_loading_screen.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

class CreateVoiceNoteScreen extends StatefulWidget {
  const CreateVoiceNoteScreen({super.key});

  @override
  State<CreateVoiceNoteScreen> createState() => _CreateVoiceNoteScreenState();
}

class _CreateVoiceNoteScreenState extends State<CreateVoiceNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();

  VoiceNoteType _selectedType = VoiceNoteType.studyNote;
  bool _isPublic = false;
  String? _audioFilePath;
  Duration _audioDuration = Duration.zero;
  bool _isUploading = false;
  String _selectedSubjectId = 'general';

  // Minimal subject list; replace with provider-backed list later if needed
  static const List<Map<String, String>> _subjects = [
    {'id': 'general', 'name': 'General'},
    {'id': 'math', 'name': 'Mathematics'},
    {'id': 'science', 'name': 'Science'},
    {'id': 'english', 'name': 'English'},
    {'id': 'history', 'name': 'History'},
    {'id': 'geography', 'name': 'Geography'},
  ];

  final List<VoiceNoteType> _noteTypes = [
    VoiceNoteType.studyNote,
    VoiceNoteType.reminder,
    VoiceNoteType.lecture,
    VoiceNoteType.practice,
    VoiceNoteType.summary,
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Create Voice Note',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.onPrimaryColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.onPrimaryColor),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          if (_audioFilePath != null)
            TextButton(
              onPressed: _isUploading ? null : _saveVoiceNote,
              child: Text(
                'Save',
                style: TextStyle(
                  color: _isUploading
                      ? context.textSecondary
                      : context.onPrimaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Consumer<VoiceNotesProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading || _isUploading) {
            return const AppLoadingScreen(message: 'Preparing voice note...');
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Frosted context banner
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.surfaceColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: context.dividerColor,
                          ),
                        ),
                        child: Text(
                          'Record or upload an audio note, then add details before saving.',
                          style: glassTextStyle(
                            ResponsiveTypography.body1(context),
                            color: context.overlayTextColor,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Audio Recording/Upload Section
                  _buildAudioSection(),

                  const SizedBox(height: 24),

                  // Voice Note Details
                  _buildDetailsSection(),

                  const SizedBox(height: 24),

                  // Voice Note Type
                  _buildTypeSection(),

                  const SizedBox(height: 24),

                  // Subject selection
                  _buildSubjectSection(),

                  const SizedBox(height: 24),

                  // Tags
                  _buildTagsSection(),

                  const SizedBox(height: 24),

                  // Privacy Settings
                  _buildPrivacySection(),

                  const SizedBox(height: 32),

                  // Save Button
                  if (_audioFilePath != null)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveVoiceNote,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'Save Voice Note',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAudioSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Audio Recording',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: context.overlayTextColor,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (_audioFilePath == null) ...[
            Text(
              'Record a new voice note or upload an audio file',
              style: glassTextStyle(
                ResponsiveTypography.body2(context),
                color: context.overlayTextColor.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: LoadingWidgets.pulseLoader(
                    context: context,
                    child: ElevatedButton.icon(
                      onPressed: _showRecorder,
                      icon: const Icon(Icons.mic),
                      label: const Text('Record'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickAudioFile,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppTheme.primaryColor),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Audio file info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.audiotrack,
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Audio File Ready',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                        ),
                        Text(
                          'Duration: ${_formatDuration(_audioDuration)}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _removeAudio,
                    icon: const Icon(Icons.close, color: AppTheme.errorColor),
                    tooltip: 'Remove Audio',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Voice Note Details',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // Title
        TextFormField(
          controller: _titleController,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.title),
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
            labelText: 'Description (Optional)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.description),
          ),
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Voice Note Type',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<VoiceNoteType>(
          initialValue: _selectedType,
          decoration: const InputDecoration(
            labelText: 'Type',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.category),
          ),
          items: _noteTypes.map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(_getTypeLabel(type)),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedType = value!;
            });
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
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _selectedSubjectId,
          decoration: const InputDecoration(
            labelText: 'Select Subject',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.menu_book),
          ),
          items: _subjects
              .map((s) => DropdownMenuItem<String>(
                    value: s['id'],
                    child: Text(s['name'] ?? ''),
                  ))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _selectedSubjectId = value);
          },
        ),
      ],
    );
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tags',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Add tags to help organize your voice notes (comma-separated)',
          style: glassTextStyle(
            ResponsiveTypography.body2(context),
            color: context.overlayTextColor.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _tagsController,
          decoration: const InputDecoration(
            labelText: 'Tags',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.tag),
            hintText: 'e.g., math, algebra, homework',
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Privacy Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Make Public'),
          subtitle: const Text(
              'Allow other students to discover and use this voice note'),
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

  String _getTypeLabel(VoiceNoteType type) {
    switch (type) {
      case VoiceNoteType.studyNote:
        return 'Study Note';
      case VoiceNoteType.reminder:
        return 'Reminder';
      case VoiceNoteType.lecture:
        return 'Lecture';
      case VoiceNoteType.practice:
        return 'Practice';
      case VoiceNoteType.summary:
        return 'Summary';
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _showRecorder() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => VoiceRecorderWidget(
        onRecordingComplete: (filePath, duration) {
          setState(() {
            _audioFilePath = filePath;
            _audioDuration = duration;
          });
          Navigator.pop(context);
        },
        onCancel: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  void _pickAudioFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _audioFilePath = file.path!;
            // For uploaded files, we'll estimate duration or get it from metadata
            _audioDuration = const Duration(minutes: 2); // Placeholder
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking audio file: $e')),
      );
    }
  }

  void _removeAudio() {
    setState(() {
      _audioFilePath = null;
      _audioDuration = Duration.zero;
    });
  }

  void _saveVoiceNote() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_audioFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please record or upload an audio file')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final voiceNotesProvider = context.read<VoiceNotesProvider>();

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      // Read audio file
      final audioFile = File(_audioFilePath!);
      final audioData = await audioFile.readAsBytes();

      // Upload audio file
      final fileName =
          'voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final audioUrl = await voiceNotesProvider.uploadAudioFile(
        userId: authProvider.user!.id,
        fileName: fileName,
        audioData: audioData,
      );

      // Parse tags
      final tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      // Create voice note
      await voiceNotesProvider.createVoiceNote(
        userId: authProvider.user!.id,
        subjectId: _selectedSubjectId,
        title: _titleController.text,
        description: _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text,
        type: _selectedType,
        audioUrl: audioUrl,
        duration: _audioDuration,
        fileSizeBytes: audioData.length,
        tags: tags,
        isPublic: _isPublic,
      );

      // Clean up local file
      if (audioFile.existsSync()) {
        await audioFile.delete();
      }

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice note created successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating voice note: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }
}
