// ignore_for_file: duplicate_import
import 'dart:typed_data';
// removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../services/chatgpt_service.dart';
import '../../services/document_service.dart';
import '../../config/environment_config.dart';
import '../../utils/logger.dart';
import '../../widgets/animations/animated_button.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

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
  List<String> _availableSubjects = [];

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

    setState(() => _isProcessing = true);

    try {
      // Show processing dialog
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
                  Icon(
                    Icons.upload_file,
                    size: 48,
                    color: Colors.blue,
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .rotate(duration: 1000.ms),
                  const SizedBox(height: 24),
                  Text(
                    'Processing your files...',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Creating flashcards and study materials',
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

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);

      if (authProvider.user == null) return;

      int processedFiles = 0;
      int totalFlashcards = 0;

      // Process each uploaded file
      for (final file in _uploadedFiles) {
        final subjectName = _fileSubjects[file.name] ?? 'General';

        // Create or get subject
        final subject =
            await _createOrGetSubject(subjectName, authProvider.user!.id);

        // Process document
        final result = await _documentService.uploadAndProcessDocument(
          userId: authProvider.user!.id,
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

      // Update study provider with new subjects
      await studyProvider.fetchSubjects(userId: authProvider.user!.id);

      if (mounted) {
        Navigator.of(context).pop(); // Close processing dialog
        setState(() => _isProcessing = false);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Successfully processed $processedFiles files and created $totalFlashcards flashcards!'),
            duration: const Duration(seconds: 3),
          ),
        );

        // Clear uploaded files
        setState(() {
          _uploadedFiles.clear();
          _fileSubjects.clear();
        });
      }
    } catch (e) {
      Logger.error('Error processing files: $e');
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
