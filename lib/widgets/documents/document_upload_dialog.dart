/// **Document Upload Dialog**
///
/// Upload documents to automatically generate flashcards using the
/// ContentToFlashcardPipelineService. Shows real-time progress.
///
/// Features:
/// - File picker integration (PDF, DOCX, TXT)
/// - Real-time pipeline progress tracking
/// - Flashcard generation settings (difficulty, quantity)
/// - Error handling with retry option
/// - Success feedback with flashcard count
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/services/content_to_flashcard_pipeline_service.dart'
    as pipeline_service;
import 'package:flaire/models/pipeline_progress.dart';
import 'package:flaire/widgets/pipeline/pipeline_progress_widget.dart';
import 'package:flaire/widgets/flashcards/flashcard_generation_settings.dart';
import 'package:flaire/theme/app_theme.dart';
import 'package:flaire/utils/logger.dart';

class DocumentUploadDialog extends StatefulWidget {
  final String courseId;
  final String courseTitle;
  final VoidCallback? onComplete;

  const DocumentUploadDialog({
    super.key,
    required this.courseId,
    required this.courseTitle,
    this.onComplete,
  });

  /// Show the upload dialog
  static Future<void> show({
    required BuildContext context,
    required String courseId,
    required String courseTitle,
    VoidCallback? onComplete,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => DocumentUploadDialog(
        courseId: courseId,
        courseTitle: courseTitle,
        onComplete: onComplete,
      ),
    );
  }

  @override
  State<DocumentUploadDialog> createState() => _DocumentUploadDialogState();
}

class _DocumentUploadDialogState extends State<DocumentUploadDialog> {
  File? _selectedFile;
  bool _isUploading = false;
  Stream<PipelineProgress>? _progressStream;
  String? _errorMessage;
  Map<String, dynamic>? _result;

  // Flashcard generation settings
  FlashcardSettings _flashcardSettings = FlashcardSettings();
  bool _showAdvancedSettings = false;

  late pipeline_service.ContentToFlashcardPipelineService _pipelineService;

  @override
  void initState() {
    super.initState();
    _pipelineService = pipeline_service.ContentToFlashcardPipelineService();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    // Show result after completion
    if (_result != null) {
      return _buildSuccessView();
    }

    // Show progress during upload
    if (_isUploading && _progressStream != null) {
      return _buildProgressView();
    }

    // Show file selection
    return _buildFileSelectionView();
  }

  Widget _buildFileSelectionView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            const Icon(
              Icons.upload_file,
              color: AppTheme.primaryColor,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Document',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    widget.courseTitle,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Info Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue[700]),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Supported formats: PDF, DOCX, TXT',
                  style: TextStyle(color: Colors.blue[900], fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Selected File Display
        if (_selectedFile != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file, color: Colors.grey[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedFile!.path.split('/').last,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _getFileSize(_selectedFile!),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => setState(() => _selectedFile = null),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Error Message
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red[900], fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.folder_open),
                label: Text(
                  _selectedFile == null ? 'Choose File' : 'Change File',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _selectedFile != null ? _uploadFile : null,
                icon: const Icon(Icons.upload),
                label: const Text('Upload'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Flashcard Generation Settings (NotebookLM-style)
        if (_selectedFile != null) ...[
          InkWell(
            onTap: () =>
                setState(() => _showAdvancedSettings = !_showAdvancedSettings),
            child: Row(
              children: [
                Icon(
                  _showAdvancedSettings ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 4),
                Text(
                  'Flashcard Settings',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ),
          if (_showAdvancedSettings) ...[
            const SizedBox(height: 12),
            FlashcardGenerationSettings(
              compact: true,
              initialSettings: _flashcardSettings,
              onSettingsChanged: (settings) {
                setState(() => _flashcardSettings = settings);
              },
            ),
          ],
          const SizedBox(height: 16),
        ],

        // Pipeline Info
        Text(
          'What happens next?',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildPipelineStep(1, 'Extract', 'Text extraction from document'),
        _buildPipelineStep(2, 'Analyze', 'AI analyzes content structure'),
        _buildPipelineStep(3, 'Generate', 'Create flashcards automatically'),
        _buildPipelineStep(4, 'Schedule', 'Build smart timetable'),
        _buildPipelineStep(5, 'Deliver', 'Schedule daily notifications'),
      ],
    );
  }

  Widget _buildPipelineStep(int number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StreamBuilder<PipelineProgress>(
          stream: _progressStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Initializing pipeline...'),
                ],
              );
            }

            final progress = snapshot.data!;

            // Check for completion
            if (progress.stage == PipelineStage.completed) {
              // Extract actual data from progress metadata
              final flashcardsCreated =
                  progress.metadata?['flashcardsCreated'] as int? ?? 0;
              final timetableEntries =
                  progress.metadata?['timetableEntriesCreated'] as int? ?? 0;
              final notificationsScheduled =
                  progress.metadata?['notificationsScheduled'] as int? ?? 0;

              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  setState(() {
                    _isUploading = false;
                    _result = {
                      'success': true,
                      'flashcardsCreated': flashcardsCreated,
                      'timetableEntriesCreated': timetableEntries,
                      'notificationsScheduled': notificationsScheduled,
                    };
                  });
                }
              });
            }

            return PipelineProgressWidget(progress: progress);
          },
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Success Icon
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.green[50],
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle, color: Colors.green, size: 50),
        ),
        const SizedBox(height: 24),

        // Success Message
        Text(
          'Upload Complete!',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Your flashcards are ready to study',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        const SizedBox(height: 24),

        // Stats
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _buildStatRow(
                Icons.style,
                'Flashcards Created',
                '${_result!['flashcardsCreated']}',
              ),
              const Divider(height: 16),
              _buildStatRow(
                Icons.calendar_month,
                'Timetable Entries',
                '${_result!['timetableEntriesCreated']}',
              ),
              const Divider(height: 16),
              _buildStatRow(
                Icons.notifications,
                'Notifications Scheduled',
                '${_result!['notificationsScheduled']}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onComplete?.call();

                  // Navigate to course detail screen to review flashcards
                  Navigator.of(context).pushNamed(
                    '/documents/course-detail',
                    arguments: {'courseId': widget.courseId},
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                ),
                child: const Text('Start Studying'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'txt'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _errorMessage = null;
        });
      }
    } catch (e) {
      Logger.error('Failed to pick file', null, e);
      setState(() {
        _errorMessage = 'Failed to select file: ${e.toString()}';
      });
    }
  }

  Future<void> _uploadFile() async {
    if (_selectedFile == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'Please sign in to upload documents';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      Logger.info('🚀 Starting document upload pipeline...');

      // Execute pipeline and get progress stream
      _progressStream = _pipelineService.executePipeline(
        userId: user.uid,
        courseId: widget.courseId,
        filePath: _selectedFile!.path,
        title: widget.courseTitle,
        flashcardSettings: _flashcardSettings,
      );

      // Listen to stream for completion
      _progressStream!.listen(
        (progress) {
          Logger.info(
            'Pipeline progress: ${progress.stage} - ${progress.progress}',
          );
        },
        onError: (error, stackTrace) {
          Logger.error('Pipeline error', null, error, stackTrace);
          if (mounted) {
            setState(() {
              _isUploading = false;
              _errorMessage = 'Upload failed: ${error.toString()}';
            });
          }
        },
      );

      setState(() {}); // Trigger rebuild to show progress
    } catch (e, stackTrace) {
      Logger.error('Failed to start pipeline', null, e, stackTrace);
      setState(() {
        _isUploading = false;
        _errorMessage = 'Upload failed: ${e.toString()}';
      });
    }
  }

  String _getFileSize(File file) {
    final bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
