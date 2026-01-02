// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/study_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/auth_provider.dart';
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

/// Study Screen for flashcard sessions
class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  bool _cleanupDone = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Run cleanup ONCE on first load
    if (!_cleanupDone) {
      await _cleanupDuplicateCourses();
      _cleanupDone = true;
    }

    await Future.wait([
      context.read<StudyProvider>().loadRecentSessions(),
      context.read<DocumentProvider>().loadCourses(),
    ]);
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
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _loadData,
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
            Text(
              l10n?.studySubjects ?? 'Study Subjects',
              style: ResponsiveTypography.headline2(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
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
              itemCount: uniqueCourses.length,
              itemBuilder: (context, index) {
                final course = uniqueCourses[index];
                return SubjectSelectionCard(
                  course: course,
                  onTap: () {
                    _startStudySession(course.id, course.title);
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
              onPressed: () {
                AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
              },
              child: Text(l10n?.uploadDocument ?? 'Upload Document'),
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

  void _showSubjectSelectionDialog() {
    final l10n = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.selectStudySubject ?? 'Select Study Subject',
            style: ResponsiveTypography.headline2(context)),
        content: Consumer<DocumentProvider>(
          builder: (context, documentProvider, child) {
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

    final result = await studyProvider.startStudySession(
      userId: userId,
      subjectId: courseId,
      type: 'flashcards',
    );

    if (result.isSuccess && result.data != null && mounted) {
      // Safely extract sessionId from result data (Map<String, dynamic>)
      final data = result.data!;
      final sessionId = data['id']?.toString() ??
          data['sessionId']?.toString() ??
          'session_${DateTime.now().millisecondsSinceEpoch}';

      AppRouter.pushNamed(
        context,
        AppRouter.flashcardSessionRoute,
        arguments: {
          'sessionId': sessionId,
          'subjectId': courseId, // Pass the actual course/subject ID
          'subject': courseTitle,
          'topic': 'General Review',
        },
      );
    } else if (mounted) {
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
