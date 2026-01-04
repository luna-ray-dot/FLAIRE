// ignore_for_file: duplicate_import, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/document_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/document_processing_service.dart';
import '../../services/document_to_study_pipeline_service.dart';
import '../../services/ocr_service.dart';
import '../../services/url_import_service.dart';
import '../../services/document_service.dart';
import '../../services/flashcard_import_export_service.dart';
import '../../services/flashcard_to_course_synthesizer.dart';
import '../../services/ai_timetable_service.dart';
import '../../services/ai/claude_service.dart';
import '../../services/chatgpt_service.dart';
import '../../services/premium_ai_service.dart';
import 'package:path_provider/path_provider.dart';
import '../../theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/logger.dart';
import 'flashcard_preview_screen.dart';
import '../../services/haptic_feedback_service.dart';
import '../../models/course_creation_progress.dart';
import '../../widgets/progress/course_creation_progress_overlay.dart';
import '../../widgets/dialogs/pipeline_retry_dialog.dart';
import '../../widgets/animated_progress_indicator.dart';

/// Document Upload Screen
class DocumentUploadScreen extends StatefulWidget {
  final String? initialSubjectId;

  const DocumentUploadScreen({super.key, this.initialSubjectId});

  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

/// Import source types for the unified upload screen
enum ImportSource {
  file('📄', 'File Upload', 'PDF, DOCX, TXT, MD'),
  camera('📷', 'Camera', 'Scan documents'),
  youtube('🎬', 'YouTube Video', 'Learn from video content'),
  quizlet('🎴', 'Quizlet', 'Import from Quizlet'),
  csv('📊', 'CSV/Anki', 'Import spreadsheet'),
  url('🔗', 'URL', 'Import from web'),
  paste('📝', 'Paste Text', 'Paste content directly');

  final String emoji;
  final String title;
  final String subtitle;
  const ImportSource(this.emoji, this.title, this.subtitle);
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Selected import source
  ImportSource _selectedSource = ImportSource.file;

  // File state
  File? _selectedFile;
  String _selectedFileName = '';
  String _selectedFileType = '';

  // Text input state (for paste/URL)
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _youtubeUrlController = TextEditingController();

  // Processing state
  bool _isProcessing = false;
  double _progress = 0.0;
  String _progressStage = '';
  String _progressDetail = '';

  // ✅ NEW: Detailed progress tracking for course creation
  final CourseCreationProgress _courseProgress = CourseCreationProgress();
  bool _useDetailedProgress = true; // Use the beautiful new progress UI

  // ✅ Retry state - cached for resume capability
  String? _lastUserId;
  String? _lastSubjectName;

  // Subject selection
  String? _selectedSubjectId;
  List<Map<String, dynamic>> _availableSubjects = [];

  // Unified Pipeline Options
  bool _useUnifiedPipeline = true; // Default ON for full study plan
  DateTime? _examDate;

  // Flashcard metadata (for flashcard-sourced courses)
  // Reserved for Phase 2: flashcard-to-lesson linking
  // ignore: unused_field
  Map<String, dynamic>? _flashcardMetadata;
  int _studyHoursPerDay = 2;

  // Import service
  final FlashcardImportExportService _importService =
      FlashcardImportExportService();

  // ✅ FIX #1: Temp file cleanup tracking
  File? _tempFileToCleanup;

  // ✅ FIX #11: Cached flashcards for retry mechanism
  // ignore: unused_field
  List<ImportedCard>? _cachedFlashcards;

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.initialSubjectId;

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _fadeController.forward();

    // ✅ FIX: Defer loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadSubjects();
      }
    });
  }

  @override
  void dispose() {
    _cleanupTempFile(); // ✅ FIX #1: Clean temp files on dispose
    _fadeController.dispose();
    _textController.dispose();
    _urlController.dispose();
    _youtubeUrlController.dispose();
    super.dispose();
  }

  /// ✅ FIX #1: Clean up temporary files to prevent memory leaks
  void _cleanupTempFile() {
    if (_tempFileToCleanup != null) {
      try {
        if (_tempFileToCleanup!.existsSync()) {
          _tempFileToCleanup!.deleteSync();
          Logger.info('🧹 Cleaned up temp file: ${_tempFileToCleanup!.path}');
        }
      } catch (e) {
        Logger.error('Failed to cleanup temp file', null, e);
      }
      _tempFileToCleanup = null;
    }
  }

  // Flag to prevent multiple default subject creations
  bool _isCreatingDefaultSubject = false;

  Future<void> _loadSubjects() async {
    try {
      final documentProvider = context.read<DocumentProvider>();
      await documentProvider.loadCourses();

      if (mounted) {
        setState(() {
          // Explicitly type as Map<String, dynamic> to avoid type inference issues
          _availableSubjects = documentProvider.courses
              .map<Map<String, dynamic>>((course) => <String, dynamic>{
                    'id': course.id,
                    'name': course.title,
                  })
              .toList();

          // If no initial subject and we have subjects, select the first one
          if (_selectedSubjectId == null && _availableSubjects.isNotEmpty) {
            _selectedSubjectId = _availableSubjects.first['id'] as String;
          }
        });

        // Auto-create default subject if none exist (OUTSIDE setState)
        // Only create if not already creating to prevent infinite loop
        if (_availableSubjects.isEmpty && !_isCreatingDefaultSubject) {
          await _createDefaultSubject();
        }
      }
    } catch (e) {
      debugPrint('Error loading subjects: $e');
    }
  }

  /// Create a default "My Documents" subject if none exist
  Future<void> _createDefaultSubject() async {
    // Set flag to prevent recursive creation
    _isCreatingDefaultSubject = true;

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId == null) {
        debugPrint('Cannot create default subject: User not authenticated');
        _isCreatingDefaultSubject = false;
        return;
      }

      // Check if "My Documents" already exists to prevent duplicates
      final existingDocs = await FirebaseFirestore.instance
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .where('title', isEqualTo: 'My Documents')
          .limit(1)
          .get();

      if (existingDocs.docs.isNotEmpty) {
        debugPrint('My Documents course already exists, skipping creation');
        _isCreatingDefaultSubject = false;
        // Reload to get the existing course
        if (mounted) {
          await _loadSubjects();
        }
        return;
      }

      // Create default course in Firestore
      await FirebaseFirestore.instance.collection('courses').add({
        'userId': userId,
        'title': 'My Documents',
        'description': 'Default subject for your uploaded documents',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'chapters': [],
        'progress': 0.0,
        'isActive': true,
      });

      debugPrint('✅ Created default "My Documents" course');

      // Reload courses to get the newly created one
      if (mounted) {
        await _loadSubjects();
      }
    } catch (e) {
      debugPrint('Error creating default subject: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create default subject: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      // Reset flag after operation completes
      _isCreatingDefaultSubject = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.15),
              AppTheme.secondaryColor.withValues(alpha: 0.1),
              AppTheme.backgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom App Bar with glassmorphism
              _buildGlassAppBar(l10n),

              // Main Content
              Expanded(
                child: _isProcessing
                    ? _buildProgressView()
                    : _buildMainContent(l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Glassmorphism app bar
  Widget _buildGlassAppBar(AppLocalizations? l10n) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: _isProcessing ? null : () => Navigator.pop(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n?.uploadDocument ?? 'Import Study Materials',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Quick action: Create Subject
              IconButton(
                icon:
                    const Icon(Icons.add_circle_outline, color: Colors.white70),
                onPressed: _showCreateSubjectDialog,
                tooltip: 'Create new subject',
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2, end: 0);
  }

  /// Main content with import sources
  Widget _buildMainContent(AppLocalizations? l10n) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Import Source Selector (Tab-like)
            _buildImportSourceSelector(),

            const SizedBox(height: 20),

            // Subject Selector
            _buildGlassSubjectSelector(l10n),

            const SizedBox(height: 20),

            // Dynamic Content based on selected source
            _buildImportContent(),

            const SizedBox(height: 20),

            // Study Plan Options
            _buildStudyPlanOptions(),

            const SizedBox(height: 20),

            // Process Button
            if (_canProcess()) _buildProcessButton(),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// Import source selector with chips
  Widget _buildImportSourceSelector() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.15),
                Colors.white.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.input, color: AppTheme.primaryColor, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Import From',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: ImportSource.values.map((source) {
                  final isSelected = _selectedSource == source;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _selectedSource = source;
                        // Clear previous selections
                        _selectedFile = null;
                        _selectedFileName = '';
                        _textController.clear();
                        _urlController.clear();
                        _youtubeUrlController.clear();
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                colors: [
                                  AppTheme.primaryColor,
                                  AppTheme.primaryColor.withValues(alpha: 0.8),
                                ],
                              )
                            : null,
                        color: isSelected
                            ? null
                            : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : Colors.white.withValues(alpha: 0.3),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(source.emoji,
                              style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 6),
                          Text(
                            source.title,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.white70,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 100.ms);
  }

  /// Dynamic import content based on source
  Widget _buildImportContent() {
    switch (_selectedSource) {
      case ImportSource.file:
        return _buildFileUploadSection();
      case ImportSource.camera:
        return _buildCameraSection();
      case ImportSource.youtube:
        return _buildYouTubeSection();
      case ImportSource.quizlet:
        return _buildQuizletSection();
      case ImportSource.csv:
        return _buildCSVAnkiSection();
      case ImportSource.url:
        return _buildURLSection();
      case ImportSource.paste:
        return _buildPasteSection();
    }
  }

  /// File upload section
  Widget _buildFileUploadSection() {
    return _buildGlassCard(
      child: Column(
        children: [
          if (_selectedFile == null) ...[
            // Upload area
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 48),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.5),
                    width: 2,
                    strokeAlign: BorderSide.strokeAlignCenter,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 56,
                      color: AppTheme.primaryColor,
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                        begin: const Offset(1, 1),
                        end: const Offset(1.1, 1.1),
                        duration: 1000.ms),
                    const SizedBox(height: 16),
                    const Text(
                      'Tap to select a file',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'PDF, DOCX, TXT, MD • Max 50MB',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Selected file preview
            _buildSelectedFilePreview(),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  /// Selected file preview
  Widget _buildSelectedFilePreview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getFileIcon(_selectedFileType),
              color: AppTheme.primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedFileName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedFileType.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: Colors.white.withValues(alpha: 0.7)),
            onPressed: () {
              setState(() {
                _selectedFile = null;
                _selectedFileName = '';
                _selectedFileType = '';
              });
            },
          ),
        ],
      ),
    );
  }

  /// Camera section
  Widget _buildCameraSection() {
    return _buildGlassCard(
      child: Column(
        children: [
          if (_selectedFile == null) ...[
            GestureDetector(
              onTap: _captureFromCamera,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 48),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.amber.withValues(alpha: 0.05),
                ),
                child: Column(
                  children: [
                    Icon(Icons.camera_alt_outlined,
                        size: 56, color: Colors.amber),
                    const SizedBox(height: 16),
                    const Text(
                      'Tap to scan document',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Take a photo of your notes, textbook, or whiteboard',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            _buildSelectedFilePreview(),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  /// Quizlet import section
  Widget _buildQuizletSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🎴', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Import from Quizlet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Paste your Quizlet export data (JSON format) below:',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            maxLines: 8,
            style:
                const TextStyle(color: Colors.white, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText:
                  '{\n  "terms": [\n    {"term": "Question", "definition": "Answer"}\n  ]\n}',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '💡 Export your Quizlet set and paste the JSON here',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  /// CSV/Anki section
  Widget _buildCSVAnkiSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Import CSV / Anki',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Format buttons
          Row(
            children: [
              Expanded(
                child: _buildFormatButton(
                    'CSV', Icons.table_chart, () => _pickCSVFile('csv')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFormatButton(
                    'TSV', Icons.view_column, () => _pickCSVFile('tsv')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFormatButton(
                    'Anki', Icons.school, () => _pickCSVFile('txt')),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (_selectedFile != null) _buildSelectedFilePreview(),

          if (_selectedFile == null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expected format:',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'CSV: front,back,tags,topic\nAnki: front\\tback\\ttags',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  Widget _buildFormatButton(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  /// YouTube video import section
  Widget _buildYouTubeSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.smart_display,
                    color: Colors.red, size: 24),
              ),
              const SizedBox(width: 12),
              const Text(
                'YouTube Video URL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Info text
          Text(
            'Generate comprehensive study materials from any YouTube educational video. '
            'Our AI will extract the content and create detailed lessons, flashcards, and study plans.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),

          // URL input field
          TextField(
            controller: _youtubeUrlController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'https://www.youtube.com/watch?v=...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              prefixIcon: Icon(Icons.link, color: AppTheme.primaryColor),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
              ),
            ),
            maxLines: 2,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 16),

          // Supported formats
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[300], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Supports: Educational videos, lectures, tutorials, documentaries',
                    style: TextStyle(
                      color: Colors.blue[100],
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Preview section (if URL is valid)
          if (_youtubeUrlController.text.trim().isNotEmpty &&
              _isValidYouTubeUrl(_youtubeUrlController.text.trim())) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green[300], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Valid YouTube URL detected',
                      style: TextStyle(
                        color: Colors.green[100],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 100.ms);
  }

  /// URL import section
  Widget _buildURLSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🔗', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Import from URL',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'https://example.com/article.pdf',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
              prefixIcon:
                  Icon(Icons.link, color: Colors.white.withValues(alpha: 0.7)),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '💡 Paste a link to a webpage, PDF, or online document',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  /// Paste text section
  Widget _buildPasteSection() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📝', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Paste Text Content',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            maxLines: 10,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText:
                  'Paste your study notes, lecture content, or any text here...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (data?.text != null) {
                    _textController.text = data!.text!;
                  }
                },
                icon: Icon(Icons.paste, color: AppTheme.primaryColor, size: 18),
                label: Text('Paste from clipboard',
                    style: TextStyle(color: AppTheme.primaryColor)),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  /// Glass card wrapper
  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  /// Glassmorphic subject selector with dropdown showing all existing subjects
  Widget _buildGlassSubjectSelector(AppLocalizations? l10n) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon and add button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.3),
                          AppTheme.primaryColor.withValues(alpha: 0.15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.folder_special_outlined,
                      color: AppTheme.primaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _useUnifiedPipeline
                              ? 'Select Subject (Optional)'
                              : 'Select Subject',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_availableSubjects.length} subjects available',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Add new subject button with glow effect
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showGlassmorphicCreateSubjectDialog();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor,
                            AppTheme.primaryColor.withValues(alpha: 0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Subject dropdown or empty state
              if (_availableSubjects.isEmpty)
                _buildEmptySubjectsState()
              else
                _buildGlassmorphicSubjectDropdown(),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: 150.ms)
        .slideY(begin: 0.1, end: 0);
  }

  /// Empty state when no subjects exist
  Widget _buildEmptySubjectsState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.withValues(alpha: 0.15),
            Colors.orange.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lightbulb_outline,
              color: Colors.orange,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No subjects yet',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap the + button to create your first subject',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Glassmorphic dropdown showing all available subjects
  Widget _buildGlassmorphicSubjectDropdown() {
    // Safely find selected subject without orElse type issues
    Map<String, dynamic>? selectedSubject;
    try {
      selectedSubject = _availableSubjects.firstWhere(
        (s) => s['id'] == _selectedSubjectId,
      );
    } catch (e) {
      // Not found - use first available or default
      if (_availableSubjects.isNotEmpty) {
        selectedSubject = _availableSubjects.first;
      }
    }

    final subjectName =
        selectedSubject?['name'] as String? ?? 'Select a subject';

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _showSubjectSelectionBottomSheet();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.12),
              Colors.white.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _selectedSubjectId != null
                ? AppTheme.primaryColor.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.2),
            width: _selectedSubjectId != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.school_outlined,
                color: AppTheme.primaryColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: TextStyle(
                      color: _selectedSubjectId != null
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (_selectedSubjectId != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Tap to change',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white.withValues(alpha: 0.7),
              size: 26,
            ),
          ],
        ),
      ),
    );
  }

  /// Show glassmorphic bottom sheet with all subjects
  void _showSubjectSelectionBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _buildGlassmorphicSubjectBottomSheet(),
    );
  }

  /// Glassmorphic bottom sheet for subject selection
  Widget _buildGlassmorphicSubjectBottomSheet() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          decoration: BoxDecoration(
            // Dark gradient matching onboarding theme
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1a1a2e).withValues(alpha: 0.95),
                const Color(0xFF16213e).withValues(alpha: 0.98),
                const Color(0xFF0f0f23).withValues(alpha: 0.98),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.2),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),

              // Header with glow effect
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryColor.withValues(alpha: 0.4),
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primaryColor.withValues(alpha: 0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.folder_special_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Subject',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_availableSubjects.length} subjects available',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Close button with glass effect
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Divider with gradient
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.15),
                      Colors.white.withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.2, 0.8, 1.0],
                  ),
                ),
              ),

              // Subject list
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: _availableSubjects.length,
                  itemBuilder: (context, index) {
                    final subject = _availableSubjects[index];
                    final isSelected = subject['id'] == _selectedSubjectId;

                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(
                            () => _selectedSubjectId = subject['id'] as String);
                        Navigator.pop(context);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppTheme.primaryColor
                                        .withValues(alpha: 0.35),
                                    AppTheme.primaryColor
                                        .withValues(alpha: 0.2),
                                  ],
                                )
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.1),
                                    Colors.white.withValues(alpha: 0.05),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryColor.withValues(alpha: 0.6)
                                : Colors.white.withValues(alpha: 0.15),
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppTheme.primaryColor
                                        .withValues(alpha: 0.25),
                                    blurRadius: 12,
                                    spreadRadius: 0,
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isSelected
                                      ? [
                                          AppTheme.primaryColor
                                              .withValues(alpha: 0.4),
                                          AppTheme.primaryColor
                                              .withValues(alpha: 0.2),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.15),
                                          Colors.white.withValues(alpha: 0.08),
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                          .withValues(alpha: 0.4)
                                      : Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Icon(
                                Icons.school_outlined,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.7),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                subject['name'] as String,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Create new subject button
              Padding(
                padding: const EdgeInsets.all(16),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _showGlassmorphicCreateSubjectDialog();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor,
                          AppTheme.primaryColor.withValues(alpha: 0.85),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.add_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'Create New Subject',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        ),
      ),
    );
  }

  /// Study plan options
  Widget _buildStudyPlanOptions() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: _useUnifiedPipeline
                    ? AppTheme.primaryColor
                    : Colors.white54,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Create Full Study Plan',
                  style: TextStyle(
                    color: _useUnifiedPipeline
                        ? AppTheme.primaryColor
                        : Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Switch.adaptive(
                value: _useUnifiedPipeline,
                onChanged: (v) => setState(() {
                  _useUnifiedPipeline = v;
                  if (!v) _examDate = null;
                }),
                activeColor: AppTheme.primaryColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Auto-create course, timetable, and flashcards from your content',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7), fontSize: 13),
          ),
          if (_useUnifiedPipeline) ...[
            const SizedBox(height: 16),

            // Exam date picker (OPTIONAL - will auto-generate 30 days if not set)
            GestureDetector(
              onTap: _selectExamDate,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _examDate != null
                        ? AppTheme.primaryColor
                        : Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: _examDate != null
                          ? AppTheme.primaryColor
                          : Colors.white54,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _examDate != null
                                ? 'Exam: ${_formatDate(_examDate!)}'
                                : 'Exam Date (Optional)',
                            style: TextStyle(
                              color: _examDate != null
                                  ? Colors.white
                                  : Colors.white54,
                              fontSize: 15,
                            ),
                          ),
                          if (_examDate == null)
                            Text(
                              'Auto-generates 30-day study plan if not set',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_examDate != null)
                      GestureDetector(
                        onTap: () => setState(() => _examDate = null),
                        child:
                            Icon(Icons.close, color: Colors.white54, size: 18),
                      )
                    else
                      Icon(Icons.chevron_right, color: Colors.white54),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Study hours slider
            Row(
              children: [
                Icon(Icons.schedule, color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Study: $_studyHoursPerDay hrs/day',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: AppTheme.primaryColor,
                thumbColor: AppTheme.primaryColor,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              ),
              child: Slider(
                value: _studyHoursPerDay.toDouble(),
                min: 1,
                max: 8,
                divisions: 7,
                onChanged: (v) => setState(() => _studyHoursPerDay = v.toInt()),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 250.ms);
  }

  /// Process button
  Widget _buildProcessButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _startProcessing,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.rocket_launch, size: 22),
            const SizedBox(width: 12),
            Text(
              _useUnifiedPipeline ? 'Create Study Plan' : 'Generate Flashcards',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: 300.ms)
        .slideY(begin: 0.2, end: 0);
  }

  /// Progress view with detailed stages
  /// Uses the new beautiful CourseCreationProgressOverlay when unified pipeline is active
  Widget _buildProgressView() {
    // ✅ Use beautiful detailed progress for unified pipeline
    if (_useUnifiedPipeline && _useDetailedProgress) {
      return CourseCreationProgressOverlay(
        progress: _courseProgress,
        onCancel: _cancelProcessing,
      );
    }

    // Fallback to simple progress view for other imports
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.15),
                    Colors.white.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getProgressIcon(),
                      size: 40,
                      color: AppTheme.primaryColor,
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .rotate(duration: 2000.ms)
                      .scale(
                          begin: const Offset(1, 1),
                          end: const Offset(1.05, 1.05),
                          duration: 1000.ms),

                  const SizedBox(height: 24),

                  // Progress percentage
                  Text(
                    '${(_progress * 100).toInt()}%',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Progress bar
                  AnimatedProgressIndicator(
                    value: _progress,
                    height: 10,
                    color: AppTheme.primaryColor,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    animationDuration: const Duration(milliseconds: 800),
                  ),

                  const SizedBox(height: 20),

                  // Stage description
                  Text(
                    _progressStage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  if (_progressDetail.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _progressDetail,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Cancel button
                  TextButton.icon(
                    onPressed: _cancelProcessing,
                    icon: Icon(Icons.cancel_outlined,
                        color: Colors.white.withValues(alpha: 0.7)),
                    label: Text(
                      'Cancel',
                      style:
                          TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _getProgressIcon() {
    if (_progress < 0.2) return Icons.file_download;
    if (_progress < 0.4) return Icons.text_snippet;
    if (_progress < 0.6) return Icons.auto_awesome;
    if (_progress < 0.8) return Icons.style;
    return Icons.check_circle;
  }

  IconData _getFileIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
      case 'md':
        return Icons.text_snippet;
      case 'csv':
      case 'tsv':
        return Icons.table_chart;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  bool _canProcess() {
    switch (_selectedSource) {
      case ImportSource.file:
      case ImportSource.camera:
      case ImportSource.csv:
        // When using the full unified pipeline, subject selection is optional
        return _selectedFile != null &&
            (_useUnifiedPipeline || _selectedSubjectId != null);
      case ImportSource.youtube:
        return _youtubeUrlController.text.trim().isNotEmpty &&
            _isValidYouTubeUrl(_youtubeUrlController.text.trim()) &&
            (_useUnifiedPipeline || _selectedSubjectId != null);
      case ImportSource.quizlet:
      case ImportSource.paste:
        // Allow processing without explicit subject when unified pipeline is ON
        return _textController.text.trim().isNotEmpty &&
            (_useUnifiedPipeline || _selectedSubjectId != null);
      case ImportSource.url:
        return _urlController.text.trim().isNotEmpty &&
            (_useUnifiedPipeline || _selectedSubjectId != null);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // ============================================================================
  // FILE PICKING METHODS
  // ============================================================================

  Future<void> _pickFile() async {
    if (_isProcessing) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'md'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        HapticFeedback.mediumImpact();
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _selectedFileName = result.files.single.name;
          _selectedFileType = result.files.single.extension ?? '';
        });
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  Future<void> _captureFromCamera() async {
    if (_isProcessing) return;

    try {
      final picker = ImagePicker();
      final photo =
          await picker.pickImage(source: ImageSource.camera, imageQuality: 85);

      if (photo != null) {
        HapticFeedback.mediumImpact();
        setState(() {
          _selectedFile = File(photo.path);
          _selectedFileName = photo.name;
          _selectedFileType = photo.path.split('.').last;
        });
      }
    } catch (e) {
      _showError('Failed to capture photo: $e');
    }
  }

  Future<void> _pickCSVFile(String extension) async {
    if (_isProcessing) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [extension, 'csv', 'tsv', 'txt'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        HapticFeedback.mediumImpact();
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _selectedFileName = result.files.single.name;
          _selectedFileType = result.files.single.extension ?? extension;
        });
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  Future<void> _selectExamDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context)
                .colorScheme
                .copyWith(primary: AppTheme.primaryColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _examDate = picked);
  }

  /// Beautiful glassmorphic dialog for creating new subjects
  /// Matches the onboarding screen style
  void _showGlassmorphicCreateSubjectDialog() {
    final controller = TextEditingController();
    final focusNode = FocusNode();

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Create Subject',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container(); // Required but not used
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );

        return ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnimation),
          child: FadeTransition(
            opacity: animation,
            child: StatefulBuilder(
              builder: (context, setDialogState) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxWidth: 400),
                            decoration: BoxDecoration(
                              // Dark gradient matching onboarding theme
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFF1a1a2e)
                                      .withValues(alpha: 0.95),
                                  const Color(0xFF16213e)
                                      .withValues(alpha: 0.98),
                                  const Color(0xFF0f0f23)
                                      .withValues(alpha: 0.98),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 30,
                                  offset: const Offset(0, 15),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Header with icon
                                Container(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppTheme.primaryColor
                                                  .withValues(alpha: 0.5),
                                              AppTheme.primaryColor
                                                  .withValues(alpha: 0.3),
                                            ],
                                          ),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppTheme.primaryColor
                                                .withValues(alpha: 0.5),
                                            width: 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primaryColor
                                                  .withValues(alpha: 0.4),
                                              blurRadius: 25,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.create_new_folder_outlined,
                                          color: Colors.white,
                                          size: 36,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      const Text(
                                        'Create New Subject',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Give your subject a memorable name',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Text input field
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.white.withValues(alpha: 0.12),
                                          Colors.white.withValues(alpha: 0.06),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: TextField(
                                      controller: controller,
                                      focusNode: focusNode,
                                      autofocus: true,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: InputDecoration(
                                        hintText:
                                            'e.g., Mathematics, History, Biology...',
                                        hintStyle: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.4),
                                          fontSize: 16,
                                        ),
                                        prefixIcon: Icon(
                                          Icons.edit_outlined,
                                          color: AppTheme.primaryColor
                                              .withValues(alpha: 0.8),
                                          size: 22,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 18,
                                        ),
                                      ),
                                      onSubmitted: (value) async {
                                        if (value.trim().isNotEmpty) {
                                          Navigator.pop(context);
                                          await _createSubject(value.trim());
                                        }
                                      },
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 24),

                                // Action buttons
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(24, 0, 24, 24),
                                  child: Row(
                                    children: [
                                      // Cancel button
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            Navigator.pop(context);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 16),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.2),
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                'Cancel',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.8),
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      // Create button
                                      Expanded(
                                        flex: 2,
                                        child: GestureDetector(
                                          onTap: () async {
                                            if (controller.text
                                                .trim()
                                                .isNotEmpty) {
                                              HapticFeedback.mediumImpact();
                                              Navigator.pop(context);
                                              await _createSubject(
                                                  controller.text.trim());
                                            } else {
                                              HapticFeedback.heavyImpact();
                                              // Show validation feedback
                                              focusNode.requestFocus();
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 16),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  AppTheme.primaryColor,
                                                  AppTheme.primaryColor
                                                      .withValues(alpha: 0.85),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppTheme.primaryColor
                                                      .withValues(alpha: 0.4),
                                                  blurRadius: 12,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: const [
                                                Icon(
                                                  Icons.add_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Create Subject',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // Keep old method for backward compatibility (routes to new one)
  void _showCreateSubjectDialog() {
    _showGlassmorphicCreateSubjectDialog();
  }

  Future<void> _createSubject(String name) async {
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      if (userId == null) return;

      final docRef =
          await FirebaseFirestore.instance.collection('courses').add({
        'userId': userId,
        'title': name,
        'description': 'Created from document upload',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'chapters': [],
        'progress': 0.0,
        'isActive': true,
      });

      await _loadSubjects();
      setState(() => _selectedSubjectId = docRef.id);
    } catch (e) {
      _showError('Failed to create subject: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
    );
  }

  void _cancelProcessing() {
    setState(() {
      _isProcessing = false;
      _progress = 0.0;
      _progressStage = '';
      _progressDetail = '';
    });
    // Reset the detailed progress tracker
    _courseProgress.reset();
  }

  // ============================================================================
  // PROCESSING METHODS
  // ============================================================================

  Future<void> _startProcessing() async {
    if (!_canProcess()) return;

    HapticFeedbackService().buttonPress();

    // Note: Exam date is now optional - will auto-generate 30-day plan if not set

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _progressStage = 'Starting...';
      _progressDetail = '';
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      if (userId == null) throw Exception('User not logged in');

      // Get subject name (optional when unified pipeline is ON)
      // Use try-catch to avoid type issues with orElse
      String subjectName;
      try {
        final subject = _availableSubjects.firstWhere(
          (s) => s['id'] == _selectedSubjectId,
        );
        subjectName = subject['name'] as String? ??
            (_useUnifiedPipeline ? 'My Documents' : 'General');
      } catch (e) {
        subjectName = _useUnifiedPipeline ? 'My Documents' : 'General';
      }

      // Cache for retry capability
      _lastUserId = userId;
      _lastSubjectName = subjectName;

      // Process based on import source
      switch (_selectedSource) {
        case ImportSource.file:
        case ImportSource.camera:
          await _processFileImport(userId, subjectName);
          break;
        case ImportSource.youtube:
          await _processYouTubeImport(userId, subjectName);
          break;
        case ImportSource.quizlet:
          await _processQuizletImport(userId, subjectName);
          break;
        case ImportSource.csv:
          await _processCSVImport(userId, subjectName);
          break;
        case ImportSource.url:
          await _processURLImport(userId, subjectName);
          break;
        case ImportSource.paste:
          await _processTextImport(userId, subjectName);
          break;
      }
    } catch (e) {
      Logger.error('Processing error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);

        // Ensure error is set in progress tracker
        if (!_courseProgress.hasError) {
          _courseProgress.setError(e.toString());
        }

        // Show beautiful retry dialog if we have any progress to preserve
        // OR if using unified pipeline
        final hasProgressToPreserve = _courseProgress.currentStageIndex > 0;
        final shouldShowRetryDialog =
            (_useUnifiedPipeline || hasProgressToPreserve) &&
                _lastUserId != null;

        if (shouldShowRetryDialog) {
          Logger.info(
              '⚡ Showing retry dialog for pipeline failure at stage: ${_courseProgress.currentStageIndex}');
          await _showRetryDialog(
              _lastUserId!, _lastSubjectName ?? 'My Documents');
        } else {
          _showError('Processing failed: $e');
        }
      }
    }
  }

  /// Show beautiful retry dialog for pipeline failures
  Future<void> _showRetryDialog(String userId, String subjectName) async {
    final failureInfo = PipelineFailureInfo.fromProgress(_courseProgress);

    await PipelineRetryDialog.show(
      context: context,
      failureInfo: failureInfo,
      onRetry: () {
        // Resume from failed stage
        _courseProgress.prepareForRetry();
        setState(() => _isProcessing = true);
        _retryPipeline(userId, subjectName);
      },
      onStartFresh: () {
        // Start completely fresh
        _courseProgress.reset();
        setState(() => _isProcessing = true);
        _processFileImport(userId, subjectName);
      },
      onCancel: () {
        // User cancelled - reset state
        _courseProgress.reset();
        setState(() => _isProcessing = false);
      },
    );
  }

  /// Retry pipeline from last checkpoint
  Future<void> _retryPipeline(String userId, String subjectName) async {
    final claudeService = ClaudeService();
    final documentService =
        DocumentService(chatGPTService: context.read<ChatGPTService>());
    final aiTimetableService = AITimetableService(
      claudeService: claudeService,
      documentService: documentService,
    );

    final pipelineService = DocumentToStudyPipelineService(
      timetable: aiTimetableService,
      claudeService: claudeService,
    );

    try {
      final result = await pipelineService.processDocumentToStudy(
        userId: userId,
        documentFile: _selectedFile!,
        examDate: _examDate,
        examSubject: subjectName,
        studyHoursPerDay: _studyHoursPerDay,
        // Note: Pipeline service handles checkpointing internally
        onProgress: (progress, stage) {
          if (mounted) {
            setState(() {
              _progress = progress;
              _progressStage = stage;
              _progressDetail = _getProgressDetail(progress);
            });
          }
        },
        onDetailedProgress: (progress, stageId, subStage, detail, stats) {
          if (mounted) {
            _courseProgress.updateProgress(
              progress: progress,
              stageId: stageId,
              subStage: subStage,
              detail: detail,
            );
            if (stats != null) {
              _courseProgress.updateFlashcardProgress(
                totalLessons: stats['totalLessons'],
                completedLessons: stats['completedLessons'],
                totalFlashcards: stats['totalFlashcards'],
                generatedFlashcards: stats['generatedFlashcards'],
                totalDiagrams: stats['totalDiagrams'],
                generatedDiagrams: stats['generatedDiagrams'],
              );
            }
          }
        },
      );

      if (!mounted) return;

      if (result.success) {
        _courseProgress.complete();
        HapticFeedbackService().success();

        await Future.delayed(const Duration(milliseconds: 800));

        await _showSuccessDialog(
          'Study Plan Created!',
          'Course: ${result.courseName}\nLessons: ${result.lessonsCreated}\nFlashcards: ${result.flashcardsGenerated}',
        );
      } else {
        _courseProgress.setError(result.error ?? 'Pipeline failed');
        // Show retry dialog again for the new failure
        if (mounted) {
          setState(() => _isProcessing = false);
          await _showRetryDialog(userId, subjectName);
        }
      }
    } catch (e) {
      _courseProgress.setError(e.toString());
      if (mounted) {
        setState(() => _isProcessing = false);
        await _showRetryDialog(userId, subjectName);
      }
    }
  }

  /// Process file import (documents)
  Future<void> _processFileImport(String userId, String subjectName) async {
    if (_selectedFile == null) return;

    // If the selected file appears to be an image, run OCR to convert to TXT
    try {
      final lowerName = _selectedFileName.toLowerCase();
      final isImage = lowerName.endsWith('.png') ||
          lowerName.endsWith('.jpg') ||
          lowerName.endsWith('.jpeg');
      if (isImage) {
        _updateProgress(0.12, '🧠 Extracting text...', 'Running OCR on image');
        final ocr = OcrService();
        final txtFile = await ocr.extractTextToTempTxt(_selectedFile!);
        setState(() {
          _selectedFile = txtFile;
          _selectedFileName = txtFile.path.split('/').last;
          _selectedFileType = 'txt';
        });
      }
    } catch (e) {
      _showError('OCR failed: $e');
      setState(() => _isProcessing = false);
      return;
    }

    if (_useUnifiedPipeline) {
      // Full study plan pipeline (exam date optional - auto-generates 30 days if null)
      await _runUnifiedPipeline(userId, subjectName);
    } else {
      // Simple flashcard generation
      await _runSimpleFlashcardGeneration(userId);
    }
  }

  /// Unified pipeline with detailed progress
  Future<void> _runUnifiedPipeline(String userId, String subjectName) async {
    // Start the detailed progress tracking
    _courseProgress.start();

    final claudeService = ClaudeService();
    final documentService =
        DocumentService(chatGPTService: context.read<ChatGPTService>());
    final aiTimetableService = AITimetableService(
      claudeService: claudeService,
      documentService: documentService,
    );

    final pipelineService = DocumentToStudyPipelineService(
      timetable: aiTimetableService,
      claudeService: claudeService,
    );

    try {
      final result = await pipelineService.processDocumentToStudy(
        userId: userId,
        documentFile: _selectedFile!,
        examDate: _examDate, // Optional - will auto-generate 30 days if null
        examSubject: subjectName,
        studyHoursPerDay: _studyHoursPerDay,
        onProgress: (progress, stage) {
          if (mounted) {
            setState(() {
              _progress = progress;
              _progressStage = stage;
              _progressDetail = _getProgressDetail(progress);
            });
          }
        },
        // ✅ NEW: Detailed progress callback for beautiful UI
        onDetailedProgress: (progress, stageId, subStage, detail, stats) {
          if (mounted) {
            _courseProgress.updateProgress(
              progress: progress,
              stageId: stageId,
              subStage: subStage,
              detail: detail,
            );
            if (stats != null) {
              _courseProgress.updateFlashcardProgress(
                totalLessons: stats['totalLessons'],
                completedLessons: stats['completedLessons'],
                totalFlashcards: stats['totalFlashcards'],
                generatedFlashcards: stats['generatedFlashcards'],
                totalDiagrams: stats['totalDiagrams'],
                generatedDiagrams: stats['generatedDiagrams'],
              );
            }
          }
        },
      );

      if (!mounted) return;

      if (result.success) {
        _courseProgress.complete();
        HapticFeedbackService().success();

        // Small delay to show completion animation
        await Future.delayed(const Duration(milliseconds: 800));

        await _showSuccessDialog(
          'Study Plan Created!',
          'Course: ${result.courseName}\nLessons: ${result.lessonsCreated}\nFlashcards: ${result.flashcardsGenerated}',
        );
      } else {
        _courseProgress.setError(result.error ?? 'Pipeline failed');
        throw Exception(result.error ?? 'Pipeline failed');
      }
    } catch (e) {
      _courseProgress.setError(e.toString());
      rethrow;
    }
  }

  String _getProgressDetail(double progress) {
    if (progress < 0.15) return 'Reading document contents...';
    if (progress < 0.3) return 'Analyzing structure and topics...';
    if (progress < 0.45) return 'Generating course outline...';
    if (progress < 0.6) return 'Creating study schedule...';
    if (progress < 0.75) return 'Generating flashcards...';
    if (progress < 0.9) return 'Saving to your library...';
    return 'Finalizing...';
  }

  /// Simple flashcard generation
  Future<void> _runSimpleFlashcardGeneration(String userId) async {
    _updateProgress(0.1, '📄 Reading document...', 'Extracting text content');

    final fileBytes = await _selectedFile!.readAsBytes();
    final documentId = DateTime.now().millisecondsSinceEpoch.toString();

    _updateProgress(0.3, '🔍 Processing...', 'Analyzing document structure');

    final processingService = DocumentProcessingService(
      chatGPTService: context.read<ChatGPTService>(),
    );

    _updateProgress(
        0.5, '✨ Generating flashcards...', 'AI is creating study cards');

    final result = await processingService.processDocumentForPreview(
      userId: userId,
      subjectId: _selectedSubjectId!,
      documentId: documentId,
      fileBytes: fileBytes,
      fileName: _selectedFileName,
      fileSize: fileBytes.length,
    );

    _updateProgress(0.9, '💾 Saving...', 'Preparing preview');

    if (!mounted) return;

    setState(() => _isProcessing = false);

    // Navigate to flashcard preview
    final savedCount = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardPreviewScreen(
          documentId: documentId,
          documentName: _selectedFileName,
          generatedCards:
              List<Map<String, dynamic>>.from(result['cards'] ?? []),
          subjectId: _selectedSubjectId!,
          userId: userId,
        ),
      ),
    );

    if (mounted && savedCount != null && savedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$savedCount flashcard(s) saved!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  /// Process Quizlet import
  Future<void> _processQuizletImport(String userId, String subjectName) async {
    _updateProgress(0.1, '🎴 Parsing Quizlet data...', 'Reading JSON format');

    final result = await _importService.importFromQuizlet(_textController.text);

    if (result.isError) {
      throw Exception(result.errorMessage);
    }

    final cards = result.data!;
    _cachedFlashcards = cards; // ✅ Cache for retry mechanism

    _updateProgress(0.2, '✨ Found ${cards.length} cards', 'Analyzing content');

    // ✅ FIX #3: Validate minimum flashcard count for unified pipeline
    if (_useUnifiedPipeline && cards.length < 5) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showError(
        'Need at least 5 flashcards for full course creation.\n'
        'You have ${cards.length} card${cards.length == 1 ? '' : 's'}. '
        'Please add more flashcards or disable "Create Full Study Plan".',
      );
      return;
    }

    // Check if unified pipeline is enabled
    if (_useUnifiedPipeline) {
      // NEW: Synthesize course from flashcards and use unified pipeline
      _updateProgress(0.3, '🧬 Synthesizing course...', 'Analyzing topics');

      final synthesizer = FlashcardToCourseSynthesizer();
      final synthesizedCourse =
          await synthesizer.synthesizeCourseFromFlashcards(
        flashcards: cards,
        subjectName: subjectName,
        sourceName: 'Quizlet Import',
      );

      // ✅ FIX #2: Check if widget still mounted after async operation
      if (!mounted) {
        // Cleanup and exit gracefully
        try {
          synthesizedCourse.documentFile.deleteSync();
        } catch (e) {
          Logger.error('Failed to cleanup after unmount', null, e);
        }
        return;
      }

      _updateProgress(
          0.5, '📚 Course created...', 'Preparing unified pipeline');

      // ✅ FIX #1: Track temp file for cleanup
      _tempFileToCleanup = synthesizedCourse.documentFile;

      // Use synthesized document with unified pipeline
      setState(() {
        _selectedFile = synthesizedCourse.documentFile;
        _selectedFileName = '${synthesizedCourse.courseTitle}.txt';
        _selectedFileType = 'txt';
      });

      // Store flashcard metadata for later linking
      _flashcardMetadata = {
        'clusters': synthesizedCourse.flashcardClusters,
        'original_cards': synthesizedCourse.originalFlashcards,
        'diagram_prompts': synthesizedCourse
            .diagramPrompts, // ✅ HIGH #2: Include diagram prompts
        'metadata': synthesizedCourse.metadata,
      };

      // Continue through unified pipeline (same as file upload)
      await _runUnifiedPipeline(userId, subjectName);

      // ✅ FIX #1: Clean up temp file after successful processing
      _cleanupTempFile();
    } else {
      // OLD: Simple flashcard import without course creation
      _updateProgress(
          0.6, '✨ Found ${cards.length} cards', 'Preparing preview');
      await _showImportPreview(userId, cards, 'Quizlet Import');
    }
  }

  /// Process CSV/Anki import
  Future<void> _processCSVImport(String userId, String subjectName) async {
    if (_selectedFile == null) return;

    _updateProgress(0.1, '📊 Reading file...', 'Parsing spreadsheet data');

    final content = await _selectedFile!.readAsString();

    final result = _selectedFileType.toLowerCase() == 'txt'
        ? await _importService.importFromAnkiText(content)
        : await _importService.importFromCSV(content);

    if (result.isError) {
      throw Exception(result.errorMessage);
    }

    final cards = result.data!;
    _cachedFlashcards = cards; // ✅ Cache for retry mechanism

    _updateProgress(0.2, '✨ Found ${cards.length} cards', 'Analyzing content');

    // ✅ FIX #3: Validate minimum flashcard count for unified pipeline
    if (_useUnifiedPipeline && cards.length < 5) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showError(
        'Need at least 5 flashcards for full course creation.\n'
        'You have ${cards.length} card${cards.length == 1 ? '' : 's'}. '
        'Please add more flashcards or disable "Create Full Study Plan".',
      );
      return;
    }

    // Check if unified pipeline is enabled
    if (_useUnifiedPipeline) {
      // NEW: Synthesize course from flashcards and use unified pipeline
      _updateProgress(0.3, '🧬 Synthesizing course...', 'Analyzing topics');

      final synthesizer = FlashcardToCourseSynthesizer();
      final importSource = _selectedFileType.toLowerCase() == 'txt'
          ? 'Anki Import'
          : 'CSV Import';
      final synthesizedCourse =
          await synthesizer.synthesizeCourseFromFlashcards(
        flashcards: cards,
        subjectName: subjectName,
        sourceName: importSource,
      );

      // ✅ FIX #2: Check if widget still mounted after async operation
      if (!mounted) {
        // Cleanup and exit gracefully
        try {
          synthesizedCourse.documentFile.deleteSync();
        } catch (e) {
          Logger.error('Failed to cleanup after unmount', null, e);
        }
        return;
      }

      _updateProgress(
          0.5, '📚 Course created...', 'Preparing unified pipeline');

      // ✅ FIX #1: Track temp file for cleanup
      _tempFileToCleanup = synthesizedCourse.documentFile;

      // Use synthesized document with unified pipeline
      setState(() {
        _selectedFile = synthesizedCourse.documentFile;
        _selectedFileName = '${synthesizedCourse.courseTitle}.txt';
        _selectedFileType = 'txt';
      });

      // Store flashcard metadata for later linking
      _flashcardMetadata = {
        'clusters': synthesizedCourse.flashcardClusters,
        'original_cards': synthesizedCourse.originalFlashcards,
        'diagram_prompts': synthesizedCourse
            .diagramPrompts, // ✅ HIGH #2: Include diagram prompts
        'metadata': synthesizedCourse.metadata,
      };

      // Continue through unified pipeline (same as file upload)
      await _runUnifiedPipeline(userId, subjectName);

      // ✅ FIX #1: Clean up temp file after successful processing
      _cleanupTempFile();
    } else {
      // OLD: Simple flashcard import without course creation
      _updateProgress(
          0.6, '✨ Found ${cards.length} cards', 'Preparing preview');
      await _showImportPreview(userId, cards, 'CSV/Anki Import');
    }
  }

  /// Process URL import
  Future<void> _processURLImport(String userId, String subjectName) async {
    _updateProgress(0.2, '🔗 Fetching content...', 'Downloading from URL');
    try {
      final urlService = UrlImportService();
      final fetched =
          await urlService.fetchToTextFile(_urlController.text.trim());

      setState(() {
        _selectedFile = fetched;
        _selectedFileName = fetched.path.split('/').last;
        _selectedFileType = _selectedFileName.split('.').last;
      });

      final effectiveSubject = (_useUnifiedPipeline && subjectName.isEmpty)
          ? 'My Documents'
          : subjectName;
      await _processFileImport(userId, effectiveSubject);
    } catch (e) {
      _showError('Failed to fetch URL: $e');
      setState(() => _isProcessing = false);
    }
  }

  /// Process text import
  Future<void> _processTextImport(String userId, String subjectName) async {
    _updateProgress(0.2, '📝 Processing text...', 'Analyzing content');

    // Create a temporary file from text
    final tempDir = await Directory.systemTemp.createTemp('flaire_');
    final tempFile = File('${tempDir.path}/pasted_content.txt');
    await tempFile.writeAsString(_textController.text);

    setState(() {
      _selectedFile = tempFile;
      _selectedFileName = 'Pasted Content';
      _selectedFileType = 'txt';
    });

    final effectiveSubject = (_useUnifiedPipeline && (subjectName.isEmpty))
        ? 'My Documents'
        : subjectName;
    await _processFileImport(userId, effectiveSubject);
  }

  /// Process YouTube video import
  Future<void> _processYouTubeImport(String userId, String subjectName) async {
    final videoUrl = _youtubeUrlController.text.trim();

    if (!_isValidYouTubeUrl(videoUrl)) {
      _showError('Invalid YouTube URL');
      setState(() => _isProcessing = false);
      return;
    }

    try {
      // Start the detailed progress tracking
      _courseProgress.start();
      _updateProgress(
          0.05, '🎬 Extracting video transcript...', 'Analyzing YouTube video');

      // Extract video ID
      final videoId = _extractYouTubeVideoId(videoUrl) ?? 'Video';

      // STEP 1: Get YouTube transcript using PremiumAIService
      _updateProgress(0.10, '📹 Processing video...', 'Extracting transcript');

      final premiumAI = PremiumAIService();
      final videoAnalysis = await premiumAI.analyzeYouTubeVideo(videoUrl);

      _updateProgress(
          0.15, '📝 Converting to study format...', 'Preparing content');

      // STEP 2: Convert transcript to "virtual document" text
      final transcriptText = '''
Video Title: ${videoAnalysis.title}
Video ID: $videoId
Difficulty: ${videoAnalysis.difficulty}

SUMMARY:
${videoAnalysis.summary}

TEACHING BREAKDOWN:
${videoAnalysis.teachingBreakdown}

KEY CONCEPTS:
${videoAnalysis.keyConcepts.map((k) => '''
- ${k.concept}: ${k.explanation}
  Analogy: ${k.analogy}
  Timestamp: ${k.timestamp}
''').join('\n')}

PREREQUISITES:
${videoAnalysis.prerequisites.join('\n')}

IMPORTANT MOMENTS:
${videoAnalysis.importantTimestamps.map((t) => '${t.time} - ${t.description} (${t.importance})').join('\n')}

PRACTICE QUESTIONS:
${videoAnalysis.practiceQuestions.join('\n')}
''';

      // STEP 3: Create temporary text file from transcript
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
          '${tempDir.path}/youtube_${videoId}_${DateTime.now().millisecondsSinceEpoch}.txt');
      await tempFile.writeAsString(transcriptText);
      _tempFileToCleanup = tempFile; // Track for cleanup

      _updateProgress(0.20, '🔄 Starting unified pipeline...',
          'Same process as document upload');

      // STEP 4: Initialize services (same as document upload)
      final claudeService = ClaudeService();
      final documentService = DocumentService(
        chatGPTService: context.read<ChatGPTService>(),
      );
      final aiTimetableService = AITimetableService(
        claudeService: claudeService,
        documentService: documentService,
      );

      final pipelineService = DocumentToStudyPipelineService(
        timetable: aiTimetableService,
        claudeService: claudeService,
      );

      // STEP 5: Process through SAME unified pipeline as documents
      final result = await pipelineService.processDocumentToStudy(
        userId: userId,
        documentFile: tempFile, // ← Virtual document from YouTube transcript
        examDate: _examDate,
        examSubject: subjectName,
        studyHoursPerDay: _studyHoursPerDay,
        onProgress: (progress, stage) {
          if (mounted) {
            setState(() {
              _progress = progress;
              _progressStage = stage;
              _progressDetail = _getYouTubeProgressDetail(progress);
            });
          }
        },
        // ✅ Detailed progress callback for beautiful UI
        onDetailedProgress: (progress, stageId, subStage, detail, stats) {
          if (mounted) {
            _courseProgress.updateProgress(
              progress: progress,
              stageId: stageId,
              subStage: subStage,
              detail: detail,
            );
            if (stats != null) {
              _courseProgress.updateFlashcardProgress(
                totalLessons: stats['totalLessons'],
                completedLessons: stats['completedLessons'],
                totalFlashcards: stats['totalFlashcards'],
                generatedFlashcards: stats['generatedFlashcards'],
                totalDiagrams: stats['totalDiagrams'],
                generatedDiagrams: stats['generatedDiagrams'],
              );
            }
          }
        },
      );

      // Cleanup temp file
      await tempFile.delete();
      _tempFileToCleanup = null;

      if (!mounted) return;

      if (result.success) {
        _courseProgress.complete();
        HapticFeedbackService().success();

        // Small delay to show completion animation
        await Future.delayed(const Duration(milliseconds: 800));

        await _showSuccessDialog(
          'YouTube Study Plan Created! 🎬',
          'Video: ${videoAnalysis.title}\n'
              'Course: ${result.courseName}\n'
              'Lessons: ${result.lessonsCreated}\n'
              'Flashcards: ${result.flashcardsGenerated}\n'
              'Study Hours: ${result.estimatedStudyHours}',
        );

        // Clear input
        _youtubeUrlController.clear();
      } else {
        _courseProgress.setError(result.error ?? 'Pipeline failed');
        throw Exception(result.error ?? 'Pipeline failed');
      }
    } catch (e) {
      Logger.error('YouTube import error: $e');
      _courseProgress.setError(e.toString());
      if (mounted) {
        _showError('YouTube import failed: ${e.toString()}');
      }
      rethrow;
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  /// Get progress detail text for YouTube processing
  String _getYouTubeProgressDetail(double progress) {
    if (progress < 0.15) return 'Extracting video transcript...';
    if (progress < 0.3) return 'Analyzing video content and structure...';
    if (progress < 0.45) return 'Creating course outline...';
    if (progress < 0.6) return 'Generating detailed lessons...';
    if (progress < 0.75) return 'Creating flashcards from video...';
    if (progress < 0.9) return 'Building study timetable...';
    return 'Finalizing study materials...';
  }

  /// Show import preview for flashcards
  Future<void> _showImportPreview(
      String userId, List<ImportedCard> cards, String sourceName) async {
    _updateProgress(1.0, '✅ Ready!', '${cards.length} cards imported');

    if (!mounted) return;
    setState(() => _isProcessing = false);

    final documentId = 'import_${DateTime.now().millisecondsSinceEpoch}';

    // Convert ImportedCard to Map format for preview screen
    final cardMaps = cards
        .map((c) => {
              'front': c.front,
              'back': c.back,
              'tags': c.tags,
              'topic': c.topic,
            })
        .toList();

    final savedCount = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardPreviewScreen(
          documentId: documentId,
          documentName: sourceName,
          generatedCards: cardMaps,
          subjectId: _selectedSubjectId!,
          userId: userId,
        ),
      ),
    );

    if (mounted && savedCount != null && savedCount > 0) {
      HapticFeedbackService().success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$savedCount flashcard(s) imported!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  void _updateProgress(double progress, String stage, String detail) {
    if (mounted) {
      setState(() {
        _progress = progress;
        _progressStage = stage;
        _progressDetail = detail;
      });
    }
  }

  /// Validate YouTube URL format
  bool _isValidYouTubeUrl(String url) {
    final youtubeRegex = RegExp(
      r'^(https?://)?(www\.)?(youtube\.com/watch\?v=|youtu\.be/|youtube\.com/embed/|youtube\.com/v/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    );
    return youtubeRegex.hasMatch(url);
  }

  /// Extract YouTube video ID from URL
  String? _extractYouTubeVideoId(String url) {
    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]+)'),
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]+)'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]+)'),
      RegExp(r'youtube\.com/v/([a-zA-Z0-9_-]+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount > 0) {
        return match.group(1);
      }
    }
    return null;
  }

  Future<void> _showSuccessDialog(String title, String message) async {
    setState(() => _isProcessing = false);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: Row(
          children: [
            Icon(Icons.check_circle, color: AppTheme.successColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        content: Text(message,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
