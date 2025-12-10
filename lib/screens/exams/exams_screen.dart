// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/exam_provider.dart';
import '../../providers/document_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/exams/exam_card.dart';
import '../../widgets/exams/upcoming_exams_list.dart';
import '../../widgets/exams/exam_history_list.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/common/glassmorphic_background.dart';
import '../../widgets/loading/skeleton_loader.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../models/exam.dart';
import '../../l10n/app_localizations.dart';

/// Exams Screen for taking practice exams
class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Defer initial data loading until after first frame to avoid
    // setState()/notifyListeners during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadData();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<ExamProvider>().loadUpcomingExams(),
      context.read<ExamProvider>().loadExamHistory(),
      context.read<DocumentProvider>().loadCourses(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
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
                    titlePadding: const EdgeInsets.only(left: 16, bottom: 56),
                    title: Text(
                      AppLocalizations.of(context)?.exams ?? 'Exams',
                      style: glassTextStyle(
                        const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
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
                  bottom: TabBar(
                    controller: _tabController,
                    indicatorColor: Colors.white,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    tabs: [
                      Tab(
                          text: AppLocalizations.of(context)?.practice ??
                              'Practice'),
                      Tab(
                          text: AppLocalizations.of(context)?.upcoming ??
                              'Upcoming'),
                      Tab(
                          text: AppLocalizations.of(context)?.history ??
                              'History'),
                    ],
                  ),
                ),

                // Content
                SliverFillRemaining(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPracticeTab(),
                      _buildUpcomingTab(),
                      _buildHistoryTab(),
                    ],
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
              currentRoute: AppRouter.examsRoute,
            ),
          ),
          // Floating Journal Button
          const FloatingJournalButton(),
        ],
      ),
    );
  }

  Widget _buildPracticeTab() {
    return Consumer2<ExamProvider, DocumentProvider>(
      builder: (context, examProvider, documentProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick Practice Section
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)?.quickPractice ??
                          'Quick Practice',
                      style: AppTheme.headline5,
                    ),
                    const SizedBox(height: AppTheme.spacingM),
                    Text(
                      AppLocalizations.of(context)?.quickPracticeDescription ??
                          'Take a practice exam to test your knowledge and improve your skills.',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingL),
                    LoadingButton(
                      onPressed:
                          examProvider.isLoading ? null : _generatePracticeExam,
                      isLoading: examProvider.isLoading,
                      text:
                          AppLocalizations.of(context)?.generatePracticeExam ??
                              'Generate Practice Exam',
                      backgroundColor: AppTheme.primaryColor,
                      icon: Icons.quiz,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Subject-based Exams
              if (documentProvider.courses.isNotEmpty) ...[
                Text(
                  AppLocalizations.of(context)?.subjectBasedExams ??
                      'Subject-based Exams',
                  style: AppTheme.headline5,
                ),
                const SizedBox(height: AppTheme.spacingM),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppTheme.spacingM,
                    mainAxisSpacing: AppTheme.spacingM,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: documentProvider.courses.length,
                  itemBuilder: (context, index) {
                    final course = documentProvider.courses[index];
                    return ExamCard(
                      title: course.title,
                      subject: course.title,
                      difficulty: course.difficulty,
                      questionCount: 20,
                      duration: 30,
                      onTap: () => _startSubjectExam(course.id, course.title),
                    );
                  },
                ),
              ] else ...[
                _buildNoCoursesCard(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildUpcomingTab() {
    return Consumer<ExamProvider>(
      builder: (context, examProvider, child) {
        if (examProvider.isLoading) {
          return _buildExamLoadingState();
        }

        if (examProvider.upcomingExams.isEmpty) {
          return _buildNoUpcomingExams();
        }

        return UpcomingExamsList(
          exams: examProvider.upcomingExams,
          onExamTap: (exam) {
            // ALL exams are proctored - always route to ProctoredExamScreen
            // Convert map to Exam object for ProctoredExamScreen
            final examObj = Exam.fromMap(exam);
            AppRouter.pushNamed(
              context,
              AppRouter.proctoredExamRoute,
              arguments: {'exam': examObj},
            );
          },
        );
      },
    );
  }

  Widget _buildHistoryTab() {
    return Consumer<ExamProvider>(
      builder: (context, examProvider, child) {
        if (examProvider.isLoading) {
          return _buildExamLoadingState();
        }

        if (examProvider.examHistory.isEmpty) {
          return _buildNoExamHistory();
        }

        return ExamHistoryList(
          exams: examProvider.examHistory,
          onExamTap: (exam) {
            AppRouter.pushNamed(
              context,
              AppRouter.examResultsRoute,
              arguments: {
                'examId': exam['id'],
                'score': exam['score'],
                'totalQuestions': exam['totalQuestions'],
              },
            );
          },
        );
      },
    );
  }

  Widget _buildExamLoadingState() {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Column(
        children: List.generate(
          3,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
            child: SkeletonLoader(
              width: screenWidth - (AppTheme.spacingM * 2),
              height: 120,
              borderRadius: 12,
              baseColor: theme.colorScheme.surfaceContainerHighest,
              highlightColor: theme.colorScheme.surface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoCoursesCard() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          const Icon(
            Icons.auto_awesome,
            size: 64,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'Auto-Generated Exams',
            style: ResponsiveTypography.headline2(context).copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Exams are automatically generated based on your study progress and covered materials. Complete some study sessions or flashcards to enable exam generation.',
            style: ResponsiveTypography.body1(context).copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingL),
          ElevatedButton.icon(
            onPressed: () {
              AppRouter.pushNamed(context, AppRouter.studyRoute);
            },
            icon: const Icon(Icons.school),
            label: const Text('Start Studying'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoUpcomingExams() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.quiz_outlined,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingL),
            Text(
              l10n?.noUpcomingExams ?? 'No Upcoming Exams',
              style: ResponsiveTypography.headline2(context).copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              l10n?.generateExamsToImprove ??
                  'Generate practice exams to improve your skills',
              style: ResponsiveTypography.body1(context).copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingXL),
            ElevatedButton(
              onPressed: _generatePracticeExam,
              child:
                  Text(l10n?.generatePracticeExam ?? 'Generate Practice Exam'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoExamHistory() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.history,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingL),
            Text(
              l10n?.noExamHistory ?? 'No Exam History',
              style: ResponsiveTypography.headline2(context).copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              l10n?.takeFirstExam ??
                  'Take your first exam to see your progress here',
              style: ResponsiveTypography.body1(context).copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingXL),
            ElevatedButton(
              onPressed: _generatePracticeExam,
              child: Text(l10n?.takePracticeExamButton ?? 'Take Practice Exam'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generatePracticeExam() async {
    final examProvider = context.read<ExamProvider>();

    final result = await examProvider.generateWeeklyExam();

    if (result.isSuccess && mounted) {
      final examData = result.data!;
      // ALL exams are proctored - convert to Exam object and use proctored route
      final examObj = Exam.fromMap(examData);
      AppRouter.pushNamed(
        context,
        AppRouter.proctoredExamRoute,
        arguments: {'exam': examObj},
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ??
              AppLocalizations.of(context)?.failedToGenerateExam ??
              'Failed to generate practice exam'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _startSubjectExam(String courseId, String courseTitle) async {
    final examProvider = context.read<ExamProvider>();

    final result = await examProvider.startExam(examId: courseId);

    if (result.isSuccess && mounted) {
      // ALL exams are proctored - need to get full exam data and use proctored route
      // The startExam result should contain exam data
      final examData = result.data ??
          {
            'id': courseId,
            'title': courseTitle,
            'userId': '',
            'subject': courseTitle,
            'totalPoints': 100,
            'timeLimit': 60,
            'questions': [],
            'topics': [],
            'difficultyDistribution': {},
            'instructions': '',
            'passingScore': 70,
            'status': 'active',
            'createdAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          };
      final examObj = Exam.fromMap(examData);
      AppRouter.pushNamed(
        context,
        AppRouter.proctoredExamRoute,
        arguments: {'exam': examObj},
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ??
              AppLocalizations.of(context)?.failedToStartExam ??
              'Failed to start exam'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
}
