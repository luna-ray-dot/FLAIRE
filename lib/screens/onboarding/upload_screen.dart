// ignore_for_file: duplicate_import
import 'dart:typed_data';
// removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../services/chatgpt_service.dart';
import '../../services/document_service.dart';
import '../../config/environment_config.dart';
import '../../widgets/animations/animated_button.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
// Removed unused loading widgets import
import '../dashboard/dashboard_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final List<UploadedFile> _uploadedFiles = [];
  final Map<String, String> _fileSubjects = {};
  bool _isProcessing = false;
  late DocumentService _documentService;

  @override
  void initState() {
    super.initState();
    // Initialize document service with ChatGPT service
    // API key is securely loaded from environment configuration
    final chatGPTService =
        ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey);
    _documentService = DocumentService(chatGPTService: chatGPTService);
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
              onPressed: _isProcessing ? null : _processAndContinue,
              text: 'Continue',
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
              'Let\'s Get Your Study Materials',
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
                    onPressed: _isProcessing ? null : _skipForNow,
                    text: 'Skip for Now',
                  ),
                ),
                if (_uploadedFiles.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: AnimatedButton(
                      onPressed: _isProcessing ? null : _processAndContinue,
                      text: _isProcessing
                          ? 'Processing...'
                          : 'Process & Continue',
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
              Text(
                'Drag files here or tap to browse',
                style: ResponsiveTypography.headline2(context)
                    .copyWith(fontWeight: FontWeight.bold)
                    .copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              )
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
                onPressed: _pickFiles,
                icon: Icons.add,
                text: 'Select Files',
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
        Text(
          'Uploaded Files (${_uploadedFiles.length})',
          style: ResponsiveTypography.headline2(context)
              .copyWith(fontWeight: FontWeight.bold)
              .copyWith(
                fontWeight: FontWeight.w600,
              ),
        )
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
                              onPressed: () => _removeFile(index),
                              icon: Icons.close,
                              text: 'Remove',
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Subject Selection
                        DropdownButtonFormField<String>(
                          initialValue: _fileSubjects[file.name],
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Mathematics',
                              child: Text('Mathematics'),
                            ),
                            DropdownMenuItem(
                              value: 'Physics',
                              child: Text('Physics'),
                            ),
                            DropdownMenuItem(
                              value: 'Chemistry',
                              child: Text('Chemistry'),
                            ),
                            DropdownMenuItem(
                              value: 'Biology',
                              child: Text('Biology'),
                            ),
                            DropdownMenuItem(
                              value: 'English',
                              child: Text('English'),
                            ),
                            DropdownMenuItem(
                              value: 'History',
                              child: Text('History'),
                            ),
                            DropdownMenuItem(
                              value: 'Other',
                              child: Text('Other'),
                            ),
                          ],
                          onChanged: file.isProcessing || file.isComplete
                              ? null
                              : (value) {
                                  setState(() {
                                    _fileSubjects[file.name] = value!;
                                  });
                                },
                        ),

                        // Progress indicator
                        if (file.isProcessing ||
                            file.isComplete ||
                            file.hasError) ...[
                          const SizedBox(height: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    file.status,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: file.hasError
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .error
                                              : file.isComplete
                                                  ? Colors.green
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  Text(
                                    '${(file.progress * 100).toInt()}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: file.progress,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  file.hasError
                                      ? Theme.of(context).colorScheme.error
                                      : file.isComplete
                                          ? Colors.green
                                          : Theme.of(context)
                                              .colorScheme
                                              .primary,
                                ),
                              ),
                              if (file.errorMessage != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  file.errorMessage!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color:
                                            Theme.of(context).colorScheme.error,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        // Add More Files Button
        AnimatedButton(
          onPressed: _pickFiles,
          icon: Icons.add,
          text: 'Add More Files',
        )
            .animate()
            .fadeIn(duration: 600.ms, delay: 200.ms)
            .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 200.ms),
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
              _fileSubjects[file.name] = 'Mathematics'; // Default subject
            }
          }
        });
      }
    } catch (e) {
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

  Future<void> _skipForNow() async {
    // Navigate to dashboard without uploading files
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const DashboardScreen(),
        ),
      );
    }
  }

  Future<void> _processAndContinue() async {
    if (_uploadedFiles.isEmpty) return;

    setState(() => _isProcessing = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Process each uploaded file with progress tracking
      int completedFiles = 0;
      final totalFiles = _uploadedFiles.length;

      for (int i = 0; i < _uploadedFiles.length; i++) {
        final file = _uploadedFiles[i];
        final subjectName = _fileSubjects[file.name] ?? 'General';

        // Update file status
        setState(() {
          _uploadedFiles[i] = file.copyWith(
            isProcessing: true,
            status: 'Processing...',
          );
        });

        // Create subject if it doesn't exist
        final subject =
            await _createOrGetSubject(subjectName, authProvider.user!.id);

        // Process document with progress tracking
        final result =
            await _documentService.uploadAndProcessDocumentWithProgress(
          userId: authProvider.user!.id,
          fileName: file.name,
          fileBytes: Uint8List.fromList(file.bytes),
          subjectName: subjectName,
          subjectId: subject.id,
          onProgress: (progress, status) {
            setState(() {
              _uploadedFiles[i] = _uploadedFiles[i].copyWith(
                progress: progress,
                status: status,
              );
            });
          },
        );

        if (result['success']) {
          completedFiles++;
          setState(() {
            _uploadedFiles[i] = _uploadedFiles[i].copyWith(
              isProcessing: false,
              isComplete: true,
              progress: 1.0,
              status: 'Complete!',
              documentId: result['documentId'],
              structure: result['structure'],
            );
          });

          // Update study provider with new subject
          await studyProvider.fetchSubjects(userId: authProvider.user!.id);
        } else {
          setState(() {
            _uploadedFiles[i] = _uploadedFiles[i].copyWith(
              isProcessing: false,
              hasError: true,
              progress: 0.0,
              status: 'Error',
              errorMessage: result['error'],
            );
          });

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

      if (mounted) {
        setState(() => _isProcessing = false);

        // Show success animation if all files processed
        if (completedFiles == totalFiles) {
          _showSuccessAnimation();
        }

        // Navigate to dashboard after a short delay
        await Future.delayed(const Duration(milliseconds: 1500));

        if (mounted) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const DashboardScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 800),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close processing dialog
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

  void _showSuccessAnimation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green)
                    .animate()
                    .scale(duration: 500.ms, curve: Curves.elasticOut),
                const SizedBox(height: 24),
                Text(
                  'Files Processed Successfully!',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your study materials are ready to use',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Auto-close after 1.5 seconds
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  Future<dynamic> _createOrGetSubject(String subjectName, String userId) async {
    // For now, create a simple subject
    // In a real app, you'd check if subject exists first
    return {
      'id': 'subject_${DateTime.now().millisecondsSinceEpoch}',
      'name': subjectName,
    };
  }
}

class UploadedFile {
  UploadedFile({
    required this.name,
    required this.size,
    required this.extension,
    required this.bytes,
    this.progress = 0.0,
    this.status = 'Pending',
    this.isProcessing = false,
    this.isComplete = false,
    this.hasError = false,
    this.errorMessage,
    this.documentId,
    this.structure,
  });

  final String name;
  final int size;
  final String extension;
  final List<int> bytes;
  double progress;
  String status;
  bool isProcessing;
  bool isComplete;
  bool hasError;
  String? errorMessage;
  String? documentId;
  Map<String, dynamic>? structure;

  UploadedFile copyWith({
    double? progress,
    String? status,
    bool? isProcessing,
    bool? isComplete,
    bool? hasError,
    String? errorMessage,
    String? documentId,
    Map<String, dynamic>? structure,
  }) {
    return UploadedFile(
      name: name,
      size: size,
      extension: extension,
      bytes: bytes,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      isProcessing: isProcessing ?? this.isProcessing,
      isComplete: isComplete ?? this.isComplete,
      hasError: hasError ?? this.hasError,
      errorMessage: errorMessage ?? this.errorMessage,
      documentId: documentId ?? this.documentId,
      structure: structure ?? this.structure,
    );
  }
}
