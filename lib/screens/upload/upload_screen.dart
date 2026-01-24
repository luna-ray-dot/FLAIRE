// ignore_for_file: duplicate_import
import 'dart:io';
import 'dart:typed_data';
// removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../services/chatgpt_service.dart';
import '../../services/document_service.dart';
import '../../services/integration_service.dart';
import '../../core/services/service_registry.dart';
import '../../config/environment_config.dart';
import '../../utils/logger.dart';
import '../../widgets/animations/animated_button.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/animated_progress_indicator.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';

/// Size threshold for background processing (500KB)
/// Files larger than this will be processed by Cloud Function
const int _backgroundProcessingThreshold = 500 * 1024; // 500KB

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final List<UploadedFile> _uploadedFiles = [];
  final Map<String, String> _fileSubjects = {};
  bool _isProcessing = false;
  bool _isCancelled = false; // Track cancellation state
  late DocumentService _documentService;
  List<String> _availableSubjects = [];

  // Unified Pipeline settings
  bool _enableUnifiedPipeline = true; // Use unified pipeline by default
  DateTime? _examDate;
  int _studyHoursPerDay = 2;
  String _pipelineProgress = '';
  double _pipelineProgressValue = 0.0;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _loadSubjects();
  }

  Future<void> _initializeServices() async {
    try {
      // Initialize ChatGPT service with API key from environment
      final chatGPTService =
          ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey);
      _documentService = DocumentService(chatGPTService: chatGPTService);
    } catch (e) {
      Logger.error('Error initializing services: $e');
    }
  }

  Future<void> _loadSubjects() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final studyProvider = Provider.of<StudyProvider>(context, listen: false);
      await studyProvider.fetchSubjects(userId: authProvider.user!.id);

      setState(() {
        // Map typed subjects to names for this screen's dropdown
        _availableSubjects = studyProvider.subjects.map((s) => s.name).toList();
        if (_availableSubjects.isEmpty) {
          _availableSubjects = [
            'Mathematics',
            'Physics',
            'Chemistry',
            'Biology',
            'English',
            'History',
            'Computer Science',
            'Other'
          ];
        }
      });
    } catch (e) {
      Logger.error('Error loading subjects: $e');
      setState(() {
        _availableSubjects = [
          'Mathematics',
          'Physics',
          'Chemistry',
          'Biology',
          'English',
          'History',
          'Computer Science',
          'Other'
        ];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Upload Study Materials',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_uploadedFiles.isNotEmpty)
            AnimatedButton(
              onPressed: _isProcessing ? null : _processFiles,
              text: 'Process',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Upload Your Study Materials',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(duration: 600.ms)
                .slideY(begin: -0.3, end: 0, duration: 600.ms),

            const SizedBox(height: 8),

            Text(
              'Upload your notes, textbooks, or any study materials. I\'ll transform them into flashcards and quizzes.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 200.ms)
                .slideY(begin: -0.2, end: 0, duration: 600.ms, delay: 200.ms),

            const SizedBox(height: 32),

            // Upload Area
            Expanded(
              child: _uploadedFiles.isEmpty
                  ? _buildUploadArea()
                  : _buildFileList(),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: 'Add Files',
                    onPressed: _isProcessing ? null : _pickFiles,
                  ),
                ),
                if (_uploadedFiles.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: AnimatedButton(
                      text: 'Process Files',
                      onPressed: _isProcessing ? null : _processFiles,
                      isLoading: _isProcessing,
                    ),
                  ),
                ],
              ],
            )
                .animate()
                .fadeIn(duration: 500.ms, delay: 400.ms)
                .slideY(begin: 0.3, end: 0, duration: 500.ms, delay: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadArea() {
    return AnimatedCard(
      child: InkWell(
        onTap: _pickFiles,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(48.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              )
                  .animate(onPlay: (c) => c.repeat())
                  .scale(duration: 2000.ms)
                  .then()
                  .scale(
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.1, 1.1),
                      duration: 1000.ms)
                  .then()
                  .scale(
                      begin: const Offset(1.1, 1.1),
                      end: const Offset(1.0, 1.0),
                      duration: 1000.ms),
              const SizedBox(height: 16),
              Text('Drag files here or tap to browse',
                      style: ResponsiveTypography.headline2(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary))
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 200.ms)
                  .slideY(begin: -0.2, end: 0, duration: 600.ms, delay: 200.ms),
              const SizedBox(height: 8),
              Text(
                'Supported: PDF, DOCX, TXT\nMax size: 50MB per file',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                textAlign: TextAlign.center,
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 400.ms)
                  .slideY(begin: -0.2, end: 0, duration: 600.ms, delay: 400.ms),
              const SizedBox(height: 24),
              AnimatedButton(
                text: 'Select Files',
                icon: Icons.add,
                onPressed: _pickFiles,
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 600.ms)
                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 600.ms),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 800.ms, delay: 300.ms).scale(
        begin: const Offset(0.9, 0.9),
        end: const Offset(1.0, 1.0),
        duration: 800.ms,
        delay: 300.ms);
  }

  Widget _buildFileList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Uploaded Files (${_uploadedFiles.length})',
                style: ResponsiveTypography.headline2(context)
                    .copyWith(fontWeight: FontWeight.w600))
            .animate()
            .fadeIn(duration: 600.ms)
            .slideY(begin: -0.2, end: 0, duration: 600.ms),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            itemCount: _uploadedFiles.length,
            itemBuilder: (context, index) {
              final file = _uploadedFiles[index];
              return AnimatedListCard(
                index: index,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _getFileIcon(file.extension),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    file.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  Text(
                                    '${(file.size / 1024 / 1024).toStringAsFixed(1)} MB',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            AnimatedButton(
                              text: 'Remove',
                              icon: Icons.close,
                              onPressed: () => _removeFile(index),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Subject Selection
                        DropdownButtonFormField<String>(
                          initialValue: _fileSubjects[file.name] ??
                              (_availableSubjects.isNotEmpty
                                  ? _availableSubjects.first
                                  : null),
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                            isDense: true,
                          ),
                          items: _availableSubjects.map((subject) {
                            return DropdownMenuItem(
                              value: subject,
                              child: Text(subject),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _fileSubjects[file.name] = value!;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _getFileIcon(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }

  Future<void> _pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'doc', 'txt'],
      );

      if (result != null) {
        setState(() {
          for (final file in result.files) {
            if (file.bytes != null && file.name.isNotEmpty) {
              _uploadedFiles.add(UploadedFile(
                name: file.name,
                size: file.bytes!.length,
                extension: file.extension ?? '',
                bytes: file.bytes!,
              ));
              _fileSubjects[file.name] = _availableSubjects.first;
            }
          }
        });
      }
    } catch (e) {
      Logger.error('Error picking files: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking files: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _removeFile(int index) {
    setState(() {
      final fileName = _uploadedFiles[index].name;
      _uploadedFiles.removeAt(index);
      _fileSubjects.remove(fileName);
    });
  }

  Future<void> _processFiles() async {
    if (_uploadedFiles.isEmpty) return;

    // Check if any files are large (>500KB) - they'll use background processing
    final largeFiles = _uploadedFiles
        .where((f) => f.size > _backgroundProcessingThreshold)
        .toList();
    // Small files are processed synchronously for instant results
    final smallFilesCount = _uploadedFiles
        .where((f) => f.size <= _backgroundProcessingThreshold)
        .length;

    if (largeFiles.isNotEmpty) {
      // Show info about background processing for large files
      final proceed = await _showLargeFileDialog(largeFiles);
      if (!proceed) return;
    }

    // Log processing mode for debugging
    Logger.info(
        'Processing ${largeFiles.length} large files (background) and $smallFilesCount small files (sync)');

    // If unified pipeline is enabled, optionally prompt for exam date
    // Note: Exam date is now optional - will auto-generate 30-day plan if not set
    if (_enableUnifiedPipeline && _examDate == null) {
      await _showExamDateDialog();
      // No longer fall back to simple processing - exam date is optional
    }

    setState(() => _isProcessing = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Reset cancellation state
      setState(() => _isCancelled = false);

      // Show processing dialog with progress
      _showPipelineProgressDialog();

      if (_enableUnifiedPipeline) {
        // === UNIFIED PIPELINE: Full automation (exam date optional) ===
        await _processWithUnifiedPipeline(authProvider.user!.id);
      } else {
        // === LEGACY: Simple flashcard generation only ===
        await _processWithSimpleMode(authProvider.user!.id);
      }

      // Check if cancelled before showing success
      if (_isCancelled) {
        Logger.info('Processing cancelled by user');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Processing cancelled'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Update study provider with new subjects
      await studyProvider.fetchSubjects(userId: authProvider.user!.id);

      if (mounted) {
        setState(() => _isProcessing = false);

        // Show background processing notification for large files
        if (largeFiles.isNotEmpty) {
          _showBackgroundProcessingNotification(largeFiles.length);
        }

        // Clear uploaded files
        setState(() {
          _uploadedFiles.clear();
          _fileSubjects.clear();
          _examDate = null;
        });
      }
    } catch (e) {
      Logger.error('Error processing files: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error processing files: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  /// Show dialog explaining background processing for large files
  Future<bool> _showLargeFileDialog(List<UploadedFile> largeFiles) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.cloud_upload,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text('Large Files Detected'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${largeFiles.length} file(s) will be processed in the background:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ...largeFiles.take(3).map((f) => Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.description, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(f.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(_formatFileSize(f.size),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                )),
            if (largeFiles.length > 3)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text('+${largeFiles.length - 3} more files...'),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You\'ll receive a notification when processing is complete. Feel free to continue using the app!',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Upload & Process'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Show notification that files are being processed in background
  void _showBackgroundProcessingNotification(int count) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.cloud_upload, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$count large file(s) are processing in the background. You\'ll be notified when ready!',
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'View Progress',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to processing progress screen
            Navigator.of(context).pushNamed(AppRouter.processingDocumentsRoute);
          },
        ),
      ),
    );
  }

  /// Format file size for display
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Show dialog to select exam date for unified pipeline
  Future<void> _showExamDateDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _ExamDateDialog(
        initialStudyHours: _studyHoursPerDay,
      ),
    );

    if (result != null) {
      setState(() {
        _examDate = result['examDate'] as DateTime?;
        _studyHoursPerDay = result['studyHours'] as int? ?? 2;
      });
    }
  }

  /// Show pipeline progress dialog
  void _showPipelineProgressDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _enableUnifiedPipeline
                          ? Icons.auto_awesome
                          : Icons.upload_file,
                      size: 48,
                      color: Colors.blue,
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .rotate(duration: 1000.ms),
                    const SizedBox(height: 24),
                    Text(
                      _enableUnifiedPipeline
                          ? 'Setting up your study plan...'
                          : 'Processing your files...',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _pipelineProgressValue > 0
                        ? AnimatedProgressIndicator(
                            value: _pipelineProgressValue,
                            height: 4,
                            color: Theme.of(context).colorScheme.primary,
                            backgroundColor: Colors.grey[300],
                          )
                        : LinearProgressIndicator(value: null),
                    const SizedBox(height: 16),
                    Text(
                      _pipelineProgress.isNotEmpty
                          ? _pipelineProgress
                          : (_enableUnifiedPipeline
                              ? 'Creating course, timetable & flashcards'
                              : 'Creating flashcards and study materials'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _isCancelled = true);
                        Navigator.of(context).pop(); // Close dialog
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel'),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Process with unified pipeline (full automation)
  Future<void> _processWithUnifiedPipeline(String userId) async {
    try {
      final integrationService = ServiceRegistry().get<IntegrationService>();
      final pipelineService = integrationService.pipelineService;

      for (final file in _uploadedFiles) {
        // Check if cancelled before processing each file
        if (_isCancelled) {
          Logger.info('Processing cancelled by user');
          return;
        }

        final subjectName = _fileSubjects[file.name] ?? 'General';

        // Create temp file from bytes
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/${file.name}');
        await tempFile.writeAsBytes(file.bytes);

        // Update progress
        setState(() {
          _pipelineProgress = 'Processing ${file.name}...';
          _pipelineProgressValue = 0.1;
        });

        // Run unified pipeline with cancellation check
        final result = await pipelineService.processDocumentToStudy(
          userId: userId,
          documentFile: tempFile,
          examDate: _examDate, // Optional - auto-generates 30-day plan if null
          examSubject: subjectName,
          studyHoursPerDay: _studyHoursPerDay,
          onProgress: (progress, stage) {
            // Check for cancellation during progress updates
            if (_isCancelled) {
              throw Exception('Processing cancelled by user');
            }
            if (mounted) {
              setState(() {
                _pipelineProgressValue = progress;
                _pipelineProgress = stage;
              });
            }
          },
        );

        // Clean up temp file
        if (await tempFile.exists()) {
          await tempFile.delete();
        }

        // Check if cancelled after processing
        if (_isCancelled) {
          Logger.info('Processing cancelled after file completion');
          return;
        }

        if (result.success) {
          Logger.info('Pipeline completed for ${file.name}');
          Logger.info('  - Course: ${result.courseName}');
          Logger.info('  - Lessons: ${result.lessonsCreated}');
          Logger.info('  - Flashcards: ${result.flashcardsGenerated}');

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '✅ ${file.name}: Created ${result.lessonsCreated} lessons with ${result.flashcardsGenerated} flashcards!',
                ),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        } else {
          Logger.error('Pipeline failed for ${file.name}: ${result.error}');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error processing ${file.name}: ${result.error}'),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        }
      }

      // Show final success dialog only if not cancelled
      if (mounted && !_isCancelled) {
        _showPipelineSuccessDialog();
      }
    } catch (e) {
      if (e.toString().contains('cancelled')) {
        Logger.info('Processing cancelled: $e');
        return;
      }
      Logger.error('Error in unified pipeline: $e');
      rethrow;
    }
  }

  /// Process with simple mode (flashcard generation only)
  Future<void> _processWithSimpleMode(String userId) async {
    int processedFiles = 0;
    int totalFlashcards = 0;

    for (final file in _uploadedFiles) {
      // Check if cancelled before processing each file
      if (_isCancelled) {
        Logger.info('Simple mode processing cancelled by user');
        return;
      }

      final subjectName = _fileSubjects[file.name] ?? 'General';

      // Create or get subject
      final subject = await _createOrGetSubject(subjectName, userId);

      // Process document
      final result = await _documentService.uploadAndProcessDocument(
        userId: userId,
        fileName: file.name,
        fileBytes: Uint8List.fromList(file.bytes),
        subjectName: subjectName,
        subjectId: subject['id'],
      );

      processedFiles++;

      if (result['success']) {
        totalFlashcards += (result['flashcardCount'] as num?)?.toInt() ?? 0;
        Logger.info(
            'Successfully processed ${file.name}: ${result['flashcardCount']} flashcards');
      } else {
        Logger.error('Error processing ${file.name}: ${result['error']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Error processing ${file.name}: ${result['error']}'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }

    // Only show success message if not cancelled
    if (mounted && !_isCancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Successfully processed $processedFiles files and created $totalFlashcards flashcards!'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// Show success dialog after pipeline completion
  void _showPipelineSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 64),
        title: const Text('Study Plan Ready! 🎉'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your documents have been processed and your personalized study plan is ready!',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.blue.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildSuccessRow(Icons.book, 'Course created'),
                    _buildSuccessRow(
                        Icons.calendar_today, 'Timetable generated'),
                    _buildSuccessRow(Icons.quiz, 'Flashcards ready'),
                    _buildSuccessRow(
                        Icons.notifications_active, 'Daily reminders set'),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushReplacementNamed('/timetable');
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('View Timetable'),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: Colors.green, size: 20),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          const Icon(Icons.check, color: Colors.green, size: 16),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _createOrGetSubject(
      String subjectName, String userId) async {
    try {
      // Check if subject already exists
      final existingSubjects = await FirebaseFirestore.instance
          .collection('subjects')
          .where('userId', isEqualTo: userId)
          .where('name', isEqualTo: subjectName)
          .get();

      if (existingSubjects.docs.isNotEmpty) {
        final doc = existingSubjects.docs.first;
        return {
          'id': doc.id,
          'name': doc.data()['name'],
        };
      }

      // Create new subject
      final docRef =
          await FirebaseFirestore.instance.collection('subjects').add({
        'userId': userId,
        'name': subjectName,
        'description': 'Subject created from uploaded documents',
        'createdAt': FieldValue.serverTimestamp(),
        'totalCards': 0,
        'documentCount': 0,
        'lastStudied': null,
        'difficulty': 'medium',
        'color': _getSubjectColor(subjectName),
      });

      return {
        'id': docRef.id,
        'name': subjectName,
      };
    } catch (e) {
      Logger.error('Error creating/getting subject: $e');
      // Return a fallback subject
      return {
        'id': 'subject_${DateTime.now().millisecondsSinceEpoch}',
        'name': subjectName,
      };
    }
  }

  String _getSubjectColor(String subjectName) {
    final colors = {
      'Mathematics': '#FF6B6B',
      'Physics': '#4ECDC4',
      'Chemistry': '#45B7D1',
      'Biology': '#96CEB4',
      'English': '#FFEAA7',
      'History': '#DDA0DD',
      'Computer Science': '#98D8C8',
      'Other': '#F7DC6F',
    };
    return colors[subjectName] ?? '#F7DC6F';
  }
}

class UploadedFile {
  UploadedFile({
    required this.name,
    required this.size,
    required this.extension,
    required this.bytes,
  });
  final String name;
  final int size;
  final String extension;
  final List<int> bytes;
}

/// Dialog to select exam date and study hours for unified pipeline
class _ExamDateDialog extends StatefulWidget {
  const _ExamDateDialog({
    required this.initialStudyHours,
  });

  final int initialStudyHours;

  @override
  State<_ExamDateDialog> createState() => _ExamDateDialogState();
}

class _ExamDateDialogState extends State<_ExamDateDialog> {
  DateTime? _selectedDate;
  late int _studyHours;

  @override
  void initState() {
    super.initState();
    _studyHours = widget.initialStudyHours;
    // Start with null - user can optionally select a date
    _selectedDate = null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.auto_awesome, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          const Text('Create Study Plan'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set up your personalized study schedule with AI-generated timetable and flashcards.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // Exam Date Selection
            Text(
              'When is your exam? (Optional)',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Leave empty for a 30-day study plan',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedDate != null
                            ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                            : 'Select exam date (optional)',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    if (_selectedDate != null)
                      GestureDetector(
                        onTap: () => setState(() => _selectedDate = null),
                        child: const Icon(Icons.close,
                            size: 20, color: Colors.grey),
                      )
                    else
                      const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Study Hours Selection
            Text(
              'Daily study time',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _studyHours.toDouble(),
                    min: 1,
                    max: 8,
                    divisions: 7,
                    label: '$_studyHours hours',
                    onChanged: (value) {
                      setState(() => _studyHours = value.round());
                    },
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_studyHours hrs/day',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Info card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline,
                      color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'AI will create daily lessons based on your schedule and adapt as you learn.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop({
            'examDate': null, // Will auto-generate 30-day plan
            'studyHours': _studyHours,
          }),
          child: const Text('Skip (30-day plan)'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.of(context).pop({
            'examDate': _selectedDate,
            'studyHours': _studyHours,
          }),
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Create Plan'),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          _selectedDate ?? DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Select your exam date',
    );

    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }
}
