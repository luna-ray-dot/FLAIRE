// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/document_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/documents/chapter_list_widget.dart';
import '../../widgets/documents/course_info_widget.dart';
import '../../widgets/documents/course_actions_widget.dart';
import '../../config/responsive_typography.dart';
import '../../models/exam.dart';

/// Course Detail Screen
class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
  });
  final String courseId;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  @override
  void initState() {
    super.initState();
    _loadCourseDetails();
  }

  Future<void> _loadCourseDetails() async {
    await context.read<DocumentProvider>().loadCourseDetails(widget.courseId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Consumer<DocumentProvider>(
        builder: (context, documentProvider, child) {
          if (documentProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final course = documentProvider.getCourseById(widget.courseId);
          if (course == null) {
            return _buildCourseNotFound();
          }

          return CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 200,
                floating: false,
                pinned: true,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    course.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  background: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                    ),
                    child: Stack(
                      children: [
                        // Course Icon
                        Positioned(
                          right: 20,
                          bottom: 20,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusL),
                            ),
                            child: const Icon(
                              Icons.school,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.white),
                    onPressed: () => _shareCourse(course),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert, color: Colors.white),
                    onPressed: () => _showCourseOptions(course),
                  ),
                ],
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Course Info
                    CourseInfoWidget(course: course),

                    const SizedBox(height: AppTheme.spacingL),

                    // Course Actions
                    CourseActionsWidget(
                      course: course,
                      onStartStudy: () => _startStudySession(course),
                      onTakeExam: () => _takeExam(course),
                      onViewAnalytics: () => _viewAnalytics(course),
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Chapters
                    ChapterListWidget(
                      chapters: course.chapters,
                      onChapterTap: (chapter) => _viewChapter(chapter),
                    ),

                    const SizedBox(height: AppTheme.spacingXL),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCourseNotFound() {
    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Course Not Found',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: AppTheme.errorColor,
              ),
              const SizedBox(height: AppTheme.spacingL),
              Text(
                'Course Not Found',
                style: AppTheme.headline5.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: AppTheme.spacingM),
              Text(
                'The course you\'re looking for doesn\'t exist or has been removed.',
                style: AppTheme.bodyLarge.copyWith(
                  color: AppTheme.textTertiary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingXL),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startStudySession(dynamic course) {
    AppRouter.pushNamed(
      context,
      AppRouter.flashcardSessionRoute,
      arguments: {
        'sessionId': 'study_${course.id}',
        'subject': course.title,
        'topic': 'General Review',
      },
    );
  }

  void _takeExam(dynamic course) {
    // ALL exams are proctored - create Exam object and route to proctored screen
    final examData = {
      'id': course.id,
      'userId': '',
      'title': '${course.title} Exam',
      'subject': course.title,
      'totalPoints': 100,
      'timeLimit': 60,
      'questions': <Map<String, dynamic>>[],
      'topics': <String>[],
      'difficultyDistribution': <String, int>{},
      'instructions': 'Complete all questions within the time limit.',
      'passingScore': 70,
      'status': 'active',
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
      'proctored': true,
    };
    final examObj = Exam.fromMap(examData);
    AppRouter.pushNamed(
      context,
      AppRouter.proctoredExamRoute,
      arguments: {'exam': examObj},
    );
  }

  void _viewAnalytics(dynamic course) {
    AppRouter.pushNamed(
      context,
      AppRouter.analyticsRoute,
      arguments: {'courseId': course.id},
    );
  }

  void _viewChapter(dynamic chapter) {
    // Navigate to chapter detail
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Chapter: ${chapter.title}'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _shareCourse(dynamic course) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sharing course: ${course.title}'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _showCourseOptions(dynamic course) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Course Options',
              style: AppTheme.headline6,
            ),
            const SizedBox(height: AppTheme.spacingL),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Course'),
              onTap: () {
                Navigator.pop(context);
                // Implement edit course
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Delete Course'),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmation(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Export Course'),
              onTap: () {
                Navigator.pop(context);
                // Implement export course
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(dynamic course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text(
            'Are you sure you want to delete "${course.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteCourse(course);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteCourse(dynamic course) {
    final documentProvider = context.read<DocumentProvider>();
    documentProvider.deleteCourse(course.id);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Course "${course.title}" deleted'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }
}
