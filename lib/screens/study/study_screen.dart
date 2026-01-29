// ignore_for_file: duplicate_import
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/study_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/adaptive_learning_service.dart';
import '../../config/environment_config.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../models/study_session.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/study/subject_selection_card.dart';
import '../../widgets/study/study_session_card.dart';
import '../../widgets/study/recent_sessions_list.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/common/glassmorphic_background.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/duplicate_course_cleanup.dart';
import '../../utils/logger.dart';

/// Study Screen for flashcard sessions
class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  bool _cleanupDone = false;
  bool _isRefreshing = false; // ✅ FIX: Add refresh state indicator

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // ✅ FIX: Set refreshing state
    if (mounted) {
      setState(() {
        _isRefreshing = true;
      });
    }

    try {
      // Run cleanup ONCE on first load
      if (!_cleanupDone) {
        await _cleanupDuplicateCourses();
        _cleanupDone = true;
      }

      await Future.wait([
        context.read<StudyProvider>().loadRecentSessions(),
        context.read<DocumentProvider>().loadCourses(),
      ]);

      // ✅ FIX: Force UI refresh after data loads
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  /// Cleanup duplicate "My Documents" courses created by the bug
  Future<void> _cleanupDuplicateCourses() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      if (userId == null) return;

      // Check if there are duplicates
      final duplicateCount =
          await DuplicateCourseCleanup.countDuplicateMyDocuments(userId);
      if (duplicateCount > 1) {
        debugPrint(
            '🚨 Found $duplicateCount duplicate "My Documents" courses - cleaning up...');

        // First cleanup duplicates
        await DuplicateCourseCleanup.cleanupDuplicateMyDocuments(
            userId: userId);

        // Then cleanup any empty courses
        await DuplicateCourseCleanup.cleanupEmptyCourses(userId: userId);

        debugPrint('✅ Cleanup complete!');
      }
    } catch (e) {
      debugPrint('Error during cleanup: $e');
    }
  }

  /// Handle document upload completion with user feedback
  Future<void> _handleDocumentUploadComplete(BuildContext context) async {
    try {
      final documentProvider = context.read<DocumentProvider>();

      // Reload courses to get newly created course
      Logger.info('🔄 Reloading courses after document upload...');
      await documentProvider.loadCourses();

      // Give Firestore a moment to propagate the changes
      await Future.delayed(const Duration(milliseconds: 500));

      // Force another reload to ensure we have the latest data
      Logger.info('🔄 Doing second reload to ensure fresh data...');
      await documentProvider.loadCourses();

      if (!mounted) return;

      final courses = documentProvider.courses;
      if (courses.isEmpty) {
        throw Exception('No courses found after document upload. '
            'The document may not have been processed correctly.');
      }

      final latestCourse = courses.first;
      Logger.info('Document upload complete: ${latestCourse.title}');

      // Show success dialog with options
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.successColor),
              SizedBox(width: 12),
              Text('Study Materials Ready!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your document has been processed:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('📚 Course: ${latestCourse.title}'),
              Text('📖 Chapters: ${latestCourse.chapters.length}'),
              Text('🎴 Flashcards: Generated and ready'),
              if (latestCourse.estimatedHours > 0)
                Text('⏱️ Study time: ${latestCourse.estimatedHours} hours'),
              SizedBox(height: 16),
              Text(
                'What would you like to do?',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('study'),
              child: Text('Start Studying'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('timetable'),
              child: Text('View Timetable'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('close'),
              child: Text('Close'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      // Handle user choice
      switch (result) {
        case 'study':
          _startStudySession(latestCourse.id, latestCourse.title);
          break;
        case 'timetable':
          AppRouter.pushNamed(context, AppRouter.timetableRoute);
          break;
        default:
          // User closed dialog, stay on study screen
          break;
      }
    } catch (e, stackTrace) {
      Logger.error(
          'Document upload completion handler failed: $e', null, e, stackTrace);

      if (!mounted) return;

      // Show user-friendly error dialog
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error, color: AppTheme.errorColor),
              SizedBox(width: 12),
              Text('Upload Failed'),
            ],
          ),
          content: Text(
              'Your document was uploaded but could not be processed:\n\n'
              '${e.toString()}\n\n'
              'Please try again or contact support if the problem persists.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                // Retry upload - navigate to document upload screen
                AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
              },
              child: Text('Retry Upload'),
            ),
          ],
        ),
      );
    }
  }

  /// Show glassmorphic delete confirmation dialog
  Future<void> _showDeleteConfirmation(
      String courseId, String courseTitle) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: ScaleTransition(
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
              ),
              child: Container(
                width: MediaQuery.of(context).size.width * 0.85,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.25),
                            Colors.white.withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.2),
                            blurRadius: 30,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Warning Icon with glow
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.red.withValues(alpha: 0.3),
                                    Colors.orange.withValues(alpha: 0.2),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.4),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withValues(alpha: 0.3),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.delete_forever_rounded,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Title
                            const Text(
                              'Delete Course?',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),

                            // Course name
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Text(
                                courseTitle,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Warning message
                            Text(
                              'This will permanently delete all flashcards and study progress for this course. This action cannot be undone.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.7),
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 28),

                            // Buttons
                            Row(
                              children: [
                                // Cancel Button
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () =>
                                        Navigator.of(context).pop(false),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                      child: Text(
                                        l10n?.cancel ?? 'Cancel',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Delete Button
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.mediumImpact();
                                      Navigator.of(context).pop(true);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.red.shade400,
                                            Colors.red.shade600,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.red
                                                .withValues(alpha: 0.4),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        l10n?.delete ?? 'Delete',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await _deleteCourse(courseId, courseTitle);
    }
  }

  /// Delete course from Firestore with FULL cascade delete
  Future<void> _deleteCourse(String courseId, String courseTitle) async {
    final documentProvider = context.read<DocumentProvider>();

    // ✅ OPTIMISTIC UI UPDATE - Remove from UI immediately
    final removedCourse = documentProvider.removeCourseOptimistically(courseId);

    if (removedCourse == null) {
      Logger.warning('⚠️ Course not found in list: $courseId');
      return;
    }

    try {
      // Show background deletion indicator (subtle, non-blocking)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Deleting "$courseTitle"...'),
                ),
              ],
            ),
            duration: const Duration(seconds: 5),
            backgroundColor: Colors.orange.shade700,
          ),
        );
      }

      // CRITICAL: Use the comprehensive cascade delete service
      // This deletes ALL related data: flashcards, documents, sessions, progress, etc.
      final adaptiveService = AdaptiveLearningService(
        apiKey: EnvironmentConfig.openAIApiKey,
      );
      await adaptiveService.deleteCourse(courseId);

      // Dismiss snackbar and show success
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showSnackBar('✅ "$courseTitle" deleted successfully');
      }

      Logger.info('✅ Backend deletion completed for: $courseTitle');
    } catch (e) {
      debugPrint('Error deleting course: $e');
      Logger.error('❌ Failed to delete course from backend: $e');

      // ❌ ROLLBACK - Re-add course to UI if backend deletion failed
      documentProvider.rollbackCourseRemoval(removedCourse);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showSnackBar(
          'Failed to delete course: $e\nCourse has been restored.',
          isError: true,
        );
      }
    }
  }

  /// Show styled snackbar
  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassmorphicScrollableScreen(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            body: CustomScrollView(
              slivers: [
                // App Bar
                SliverAppBar(
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  backgroundColor: Colors.black.withValues(alpha: 0.3),
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      l10n?.study ?? 'Study',
                      style: glassTextStyle(
                        ResponsiveTypography.headline2(context),
                        color: Colors.white,
                      ),
                    ),
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.2),
                            Theme.of(context)
                                .colorScheme
                                .secondary
                                .withValues(alpha: 0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    // ✅ FIX: Refresh button with loading indicator
                    IconButton(
                      icon: _isRefreshing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _isRefreshing ? null : _loadData,
                      tooltip: _isRefreshing ? 'Refreshing...' : 'Refresh',
                    ),
                  ],
                ),

                // Content
                SliverPadding(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Quick Start Section
                      _buildQuickStartSection(),

                      const SizedBox(height: AppTheme.spacingL),

                      // Subject Selection
                      _buildSubjectSelection(),

                      const SizedBox(height: AppTheme.spacingL),

                      // Recent Sessions
                      _buildRecentSessions(),

                      // Bottom padding for glassmorphic nav bar
                      const SizedBox(height: 100),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          // Glassmorphic Bottom Navigation
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassmorphicBottomNav(
              currentRoute: AppRouter.studyRoute,
            ),
          ),
          // Floating Journal Button
          const FloatingJournalButton(),
        ],
      ),
    );
  }

  Widget _buildQuickStartSection() {
    final l10n = AppLocalizations.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.quickStart ?? 'Quick Start',
              style: ResponsiveTypography.headline2(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              l10n?.quickStartDescription ??
                  'Start a study session with AI-generated flashcards tailored to your learning style.',
              style: ResponsiveTypography.body1(context).copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingL),
            Consumer<StudyProvider>(
              builder: (context, studyProvider, child) {
                return LoadingButton(
                  onPressed: studyProvider.isLoading
                      ? null
                      : () {
                          _showSubjectSelectionDialog();
                        },
                  isLoading: studyProvider.isLoading,
                  text: l10n?.startStudySession ?? 'Start Study Session',
                  backgroundColor: AppTheme.primaryColor,
                  icon: Icons.school,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelection() {
    final l10n = AppLocalizations.of(context);

    return Consumer<DocumentProvider>(
      builder: (context, documentProvider, child) {
        if (documentProvider.courses.isEmpty) {
          return _buildNoCoursesCard();
        }

        // Deduplicate courses by title - keep only the first occurrence
        final seenTitles = <String>{};
        final uniqueCourses = documentProvider.courses.where((course) {
          if (seenTitles.contains(course.title)) {
            return false; // Skip duplicate
          }
          seenTitles.add(course.title);
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n?.studySubjects ?? 'Study Subjects',
                  style: ResponsiveTypography.headline2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Always-visible upload button
                TextButton.icon(
                  onPressed: () {
                    AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n?.uploadDocument ?? 'Upload'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppTheme.spacingM,
                mainAxisSpacing: AppTheme.spacingM,
                childAspectRatio: 1.0, // Changed from 1.2 to give more height
              ),
              // Add 1 for the "Upload More" card at the end
              itemCount: uniqueCourses.length + 1,
              itemBuilder: (context, index) {
                // Last item is the "Upload More" card
                if (index == uniqueCourses.length) {
                  return _buildUploadMoreCard();
                }
                final course = uniqueCourses[index];
                return SubjectSelectionCard(
                  course: course,
                  onTap: () {
                    _startStudySession(course.id, course.title);
                  },
                  onLongPress: () {
                    _showDeleteConfirmation(course.id, course.title);
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoCoursesCard() {
    final l10n = AppLocalizations.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          children: [
            const Icon(
              Icons.upload_file,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              l10n?.noStudyMaterials ?? 'No Study Materials',
              style: ResponsiveTypography.headline3(context).copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              l10n?.uploadDocumentsPrompt ??
                  'Upload documents to create personalized study sessions',
              style: ResponsiveTypography.body1(context).copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingL),
            ElevatedButton(
              onPressed: () async {
                final uploaded = await AppRouter.pushNamed(
                  context,
                  AppRouter.documentUploadRoute,
                );

                // If document was uploaded, show completion dialog
                if (uploaded == true && mounted) {
                  await _handleDocumentUploadComplete(context);
                }
              },
              child: Text(l10n?.uploadDocument ?? 'Upload Document'),
            ),
          ],
        ),
      ),
    );
  }

  /// Card shown in the grid to allow uploading more documents
  Widget _buildUploadMoreCard() {
    final l10n = AppLocalizations.of(context);

    return GestureDetector(
      onTap: () async {
        final uploaded = await AppRouter.pushNamed(
          context,
          AppRouter.documentUploadRoute,
        );

        // If document was uploaded, show completion dialog
        if (uploaded == true && mounted) {
          await _handleDocumentUploadComplete(context);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          border: Border.all(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            width: 2,
            strokeAlign: BorderSide.strokeAlignCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add_rounded,
                size: 32,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              l10n?.uploadDocument ?? 'Upload More',
              style: ResponsiveTypography.body1(context).copyWith(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingXS),
            Text(
              'PDF, DOCX, TXT',
              style: ResponsiveTypography.caption1(context).copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSessions() {
    final l10n = AppLocalizations.of(context);

    return Consumer<StudyProvider>(
      builder: (context, studyProvider, child) {
        if (studyProvider.recentSessions.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n?.recentSessions ?? 'Recent Sessions',
                  style: ResponsiveTypography.headline2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    AppRouter.pushNamed(context, AppRouter.analyticsRoute);
                  },
                  child: Text(l10n?.viewAll ?? 'View All'),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            // Show as cards if there are few sessions, otherwise use list
            studyProvider.recentSessions.length <= 2
                ? Column(
                    children:
                        studyProvider.recentSessions.take(3).map((sessionData) {
                      try {
                        final session = StudySession.fromMap(sessionData);
                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppTheme.spacingM),
                          child: StudySessionCard(
                            session: session,
                            onTap: () {
                              AppRouter.pushNamed(
                                context,
                                AppRouter.analyticsRoute,
                              );
                            },
                          ),
                        );
                      } catch (e) {
                        return const SizedBox.shrink();
                      }
                    }).toList(),
                  )
                : RecentSessionsList(
                    sessions: studyProvider.recentSessions.take(3).toList(),
                  ),
          ],
        );
      },
    );
  }

  void _showSubjectSelectionDialog() async {
    final l10n = AppLocalizations.of(context);
    final documentProvider =
        Provider.of<DocumentProvider>(context, listen: false);

    // Refresh courses before showing dialog
    Logger.info('🔄 Refreshing courses before showing dialog...');
    await documentProvider.loadCourses();
    Logger.info('📚 Courses loaded: ${documentProvider.courses.length}');

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.selectStudySubject ?? 'Select Study Subject',
            style: ResponsiveTypography.headline2(context)),
        content: Consumer<DocumentProvider>(
          builder: (context, documentProvider, child) {
            Logger.info(
                '🎯 Dialog rendering with ${documentProvider.courses.length} courses');
            if (documentProvider.courses.isEmpty) {
              return Text(
                l10n?.noCoursesAvailable ??
                    'No courses available. Please upload a document first.',
                style: ResponsiveTypography.body1(context),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: documentProvider.courses.map((course) {
                return ListTile(
                  title: Text(course.title),
                  subtitle: Text(
                      '${course.chapters.length} ${l10n?.chapters ?? 'chapters'}'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _startStudySession(course.id, course.title);
                  },
                );
              }).toList(),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _startStudySession(String courseId, String courseTitle) async {
    final studyProvider = context.read<StudyProvider>();
    final authProvider = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context);

    // Get the authenticated user ID
    final userId = authProvider.user?.id;
    if (userId == null || userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.pleaseSignInToContinue ??
                'Please sign in to start a study session'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      }
      return;
    }

    // Note: We check for flashcards in Firestore directly, not chapters.
    // Chapters are optional course metadata, but flashcards are what matter for studying.
    // The flashcard check below will handle courses without generated content.

    // Validate that courseId is not empty
    if (courseId.isEmpty) {
      Logger.error('⚠️ courseId is empty - cannot query flashcards');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid course ID - cannot load flashcards'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Check if course has flashcards before starting session.
    // IMPORTANT: Flashcards are stored in the top-level `flashcards` collection
    // with `userId` + `courseId` fields (see document_to_study_pipeline_service.dart).
    Logger.debug(
        '🔍 FLASHCARD CHECK: Querying flashcards for userId=$userId, courseId=$courseId (using courseId field)');
    Logger.debug(
        '📊 Executing query: flashcards.where(userId == $userId AND courseId == $courseId)');
    try {
      final flashcardsSnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('courseId', isEqualTo: courseId)
          .limit(1)
          .get();

      Logger.debug(
          '✅ Query returned ${flashcardsSnapshot.docs.length} documents');

      if (flashcardsSnapshot.docs.isNotEmpty) {
        Logger.debug(
            '📄 Sample flashcard data: ${flashcardsSnapshot.docs.first.data()}');
      }

      if (flashcardsSnapshot.docs.isEmpty) {
        Logger.debug('⚠️ NO FLASHCARDS FOUND - Showing dialog');
        if (!mounted) return;

        // Show helpful dialog
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text('No Flashcards Yet'),
              ],
            ),
            content: Text(
              'This course doesn\'t have any flashcards yet.\n\n'
              'Flashcards are generated automatically when you upload a document. '
              'Would you like to upload a document now?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Maybe Later'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                ),
                child: Text('Upload Document'),
              ),
            ],
          ),
        );
        return;
      }

      Logger.debug('✅ FLASHCARDS EXIST - Starting study session...');
    } catch (e) {
      Logger.error('❌ Error checking flashcards: $e');
      // Continue anyway - let the session screen handle empty state
    }

    Logger.debug('🎯 Calling studyProvider.startStudySession...');
    final result = await studyProvider.startStudySession(
      userId: userId,
      subjectId: courseId,
      type: 'flashcards',
    );

    Logger.debug(
        '📊 Study session result: success=${result.isSuccess}, hasData=${result.data != null}');

    if (result.isSuccess && result.data != null && mounted) {
      // Safely extract sessionId from result data (Map<String, dynamic>)
      final data = result.data!;
      final sessionId = data['id']?.toString() ??
          data['sessionId']?.toString() ??
          'session_${DateTime.now().millisecondsSinceEpoch}';

      Logger.debug(
          '🚀 Navigating to flashcard session: sessionId=$sessionId, courseId=$courseId');

      AppRouter.pushNamed(
        context,
        AppRouter.flashcardSessionRoute,
        arguments: {
          'sessionId': sessionId,
          'subjectId': courseId, // Pass the actual course/subject ID
          'subject': courseTitle,
          'topic':
              null, // Don't filter by topic - load all flashcards for the course
        },
      );

      Logger.debug('✅ Navigation completed');
    } else if (mounted) {
      Logger.error('❌ Study session failed: ${result.errorMessage}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ??
              l10n?.failedToStartSession ??
              'Failed to start study session'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
}
