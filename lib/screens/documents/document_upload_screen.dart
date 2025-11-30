// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import '../../providers/document_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/document_processing_service.dart';
import '../../services/chatgpt_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/documents/file_picker_widget.dart';
import '../../widgets/documents/upload_progress_widget.dart';
import '../../widgets/documents/upload_preview_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../l10n/app_localizations.dart';
import 'flashcard_preview_screen.dart';

/// Document Upload Screen
class DocumentUploadScreen extends StatefulWidget {
  final String? initialSubjectId;

  const DocumentUploadScreen({super.key, this.initialSubjectId});

  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen> {
  File? _selectedFile;
  String _selectedFileName = '';
  String _selectedFileType = '';
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String _uploadStatus = '';
  String? _selectedSubjectId;
  List<Map<String, dynamic>> _availableSubjects = [];

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.initialSubjectId;
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    try {
      final documentProvider = context.read<DocumentProvider>();
      await documentProvider.loadCourses();

      if (mounted) {
        setState(() {
          _availableSubjects = documentProvider.courses
              .map((course) => {
                    'id': course.id,
                    'name': course.title,
                  })
              .toList();

          // If no initial subject and we have subjects, select the first one
          if (_selectedSubjectId == null && _availableSubjects.isNotEmpty) {
            _selectedSubjectId = _availableSubjects.first['id'] as String;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading subjects: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          l10n?.uploadDocument ?? 'Upload Document',
          style: Theme.of(context).textTheme.titleLarge!,
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: AppTheme.primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Frosted info banner (uses dart:ui ImageFilter)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    l10n?.uploadDocumentsEnhanceLearning ??
                        'Upload documents to enhance your learning. Supported formats below.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            // Upload Instructions
            _buildUploadInstructions(),

            const SizedBox(height: AppTheme.spacingL),

            // Subject Selector
            _buildSubjectSelector(),

            const SizedBox(height: AppTheme.spacingL),

            // File Picker
            if (_selectedFile == null) ...[
              FilePickerWidget(
                onFileSelected: _onFileSelected,
              ),
            ] else ...[
              // File Preview
              UploadPreviewWidget(
                fileName: _selectedFileName,
                fileType: _selectedFileType,
                file: _selectedFile!,
                onRemove: _removeFile,
                onUpload: _startUpload,
                isUploading: _isUploading,
              ),
            ],

            const SizedBox(height: AppTheme.spacingL),

            // Upload Progress
            if (_isUploading) ...[
              UploadProgressWidget(
                progress: _uploadProgress,
                status: _uploadStatus,
                onCancel: _cancelUpload,
              ),
            ],

            const SizedBox(height: AppTheme.spacingL),

            // Supported Formats
            _buildSupportedFormats(),

            const SizedBox(height: AppTheme.spacingL),

            // Upload Tips
            _buildUploadTips(),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelector() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_outlined,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                l10n?.selectSubject ?? 'Select Subject',
                style: AppTheme.headline6,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          if (_availableSubjects.isEmpty)
            Column(
              children: [
                Text(
                  l10n?.noSubjectsFound ??
                      'No subjects found. Create a subject first.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                ElevatedButton.icon(
                  onPressed: _loadSubjects,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n?.refresh ?? 'Refresh'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            )
          else
            DropdownButtonFormField<String>(
              initialValue: _selectedSubjectId,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.backgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  borderSide: BorderSide(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  borderSide: BorderSide(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryColor,
                    width: 2,
                  ),
                ),
              ),
              items: _availableSubjects.map((subject) {
                return DropdownMenuItem<String>(
                  value: subject['id'] as String,
                  child: Text(subject['name'] as String),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedSubjectId = value;
                });
              },
              hint: Text(l10n?.selectSubjectForDocument ??
                  'Select a subject for this document'),
            ),
        ],
      ),
    );
  }

  Widget _buildUploadInstructions() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.info_outline,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                l10n?.uploadInstructions ?? 'Upload Instructions',
                style: AppTheme.headline5,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            l10n?.uploadInstructionsDescription ??
                'Upload your study materials to create personalized flashcards, practice exams, and study sessions.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportedFormats() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.supportedFormats ?? 'Supported Formats',
            style: AppTheme.headline6,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildFormatItem(
                    l10n?.pdf ?? 'PDF',
                    l10n?.portableDocumentFormat ?? 'Portable Document Format',
                    Icons.picture_as_pdf),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildFormatItem(l10n?.docx ?? 'DOCX',
                    l10n?.microsoftWord ?? 'Microsoft Word', Icons.description),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildFormatItem(l10n?.txt ?? 'TXT',
                    l10n?.plainText ?? 'Plain Text', Icons.text_snippet),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildFormatItem(
                    l10n?.md ?? 'MD', l10n?.markdown ?? 'Markdown', Icons.code),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormatItem(String format, String description, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppTheme.primaryColor,
            size: 24,
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            format,
            style: AppTheme.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingXS),
          Text(
            description,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildUploadTips() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline,
                color: AppTheme.warningColor,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                l10n?.uploadTips ?? 'Upload Tips',
                style: AppTheme.headline6,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildTipItem(l10n?.uploadTip1 ??
              '• Use clear, high-quality documents for better text extraction'),
          _buildTipItem(l10n?.uploadTip2 ??
              '• Organize content with headings and bullet points'),
          _buildTipItem(l10n?.uploadTip3 ??
              '• Keep file size under 10MB for faster processing'),
          _buildTipItem(l10n?.uploadTip4 ??
              '• Ensure text is selectable (not scanned images)'),
        ],
      ),
    );
  }

  Widget _buildTipItem(String tip) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
      child: Text(
        tip,
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }

  void _onFileSelected(File file, String fileName, String fileType) {
    setState(() {
      _selectedFile = file;
      _selectedFileName = fileName;
      _selectedFileType = fileType;
    });
  }

  void _removeFile() {
    setState(() {
      _selectedFile = null;
      _selectedFileName = '';
      _selectedFileType = '';
    });
  }

  Future<void> _startUpload() async {
    if (_selectedFile == null) return;
    final l10n = AppLocalizations.of(context);

    // Validate subject selection
    if (_selectedSubjectId == null || _selectedSubjectId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.pleaseSelectSubject ??
              'Please select a subject for this document'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
      _uploadStatus = l10n?.preparingUpload ?? 'Preparing upload...';
    });

    try {
      final documentProvider = context.read<DocumentProvider>();

      // Get user ID from auth
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception(l10n?.userNotLoggedIn ?? 'User not logged in');
      }

      // Use the selected subject ID
      final String subjectId = _selectedSubjectId!;

      // Upload progress simulation
      setState(() {
        _uploadProgress = 0.1;
        _uploadStatus = l10n?.uploadingFile ?? 'Uploading file...';
      });

      // Upload file and create document record
      final result = await documentProvider.uploadDocument(
        filePath: _selectedFile!.path,
        fileName: _selectedFileName,
      );

      if (!result.isSuccess) {
        throw Exception(
            result.errorMessage ?? l10n?.uploadFailed ?? 'Upload failed');
      }

      setState(() {
        _uploadProgress = 0.4;
        _uploadStatus = l10n?.processingDocument ?? 'Processing document...';
      });

      // Get document ID from result
      // The documentProvider.uploadDocument returns a Course, but we need the document ID
      // For now, create a new document record
      final documentId = DateTime.now().millisecondsSinceEpoch.toString();

      setState(() {
        _uploadProgress = 0.6;
        _uploadStatus = l10n?.extractingTextGeneratingFlashcards ??
            'Extracting text and generating flashcards...';
      });

      // Read file bytes
      final fileBytes = await _selectedFile!.readAsBytes();

      // Process document and generate flashcards
      final processingService = DocumentProcessingService(
        chatGPTService: context.read<ChatGPTService>(),
      );

      final processingResult =
          await processingService.processDocumentForPreview(
        userId: userId,
        subjectId: subjectId,
        documentId: documentId,
        fileBytes: fileBytes,
        fileName: _selectedFileName,
        fileSize: fileBytes.length,
      );

      setState(() {
        _uploadProgress = 1.0;
        _uploadStatus = l10n?.processingComplete ?? 'Processing complete!';
      });

      if (!mounted) return;

      // Navigate to flashcard preview screen
      final savedCount = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (context) => FlashcardPreviewScreen(
            documentId: documentId,
            documentName: _selectedFileName,
            generatedCards: List<Map<String, dynamic>>.from(
              processingResult['cards'] ?? [],
            ),
            subjectId: subjectId,
            userId: userId,
          ),
        ),
      );

      if (!mounted) return;

      // Show success message
      if (savedCount != null && savedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.documentUploadedSuccessfully(savedCount) ??
                  'Document uploaded and $savedCount flashcard(s) saved successfully!',
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context);
      } else {
        // User cancelled or no cards saved
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _uploadStatus = '${l10n?.uploadFailed ?? 'Upload failed'}: $e';
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n?.error ?? 'Error'}: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _cancelUpload() {
    setState(() {
      _isUploading = false;
      _uploadProgress = 0.0;
      _uploadStatus = '';
    });
  }
}
