// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../providers/adaptive_learning_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/app_loading_screen.dart';
import '../../widgets/ui/glass_card.dart';
import 'create_course_screen.dart';
import 'course_detail_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/auth_provider.dart';
import 'daily_study_screen.dart';
import '../../widgets/common/app_background.dart';

class AdaptiveLearningScreen extends StatefulWidget {
  const AdaptiveLearningScreen({super.key});

  @override
  State<AdaptiveLearningScreen> createState() => _AdaptiveLearningScreenState();
}

class _AdaptiveLearningScreenState extends State<AdaptiveLearningScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final provider = context.read<AdaptiveLearningProvider>();
    final auth = context.read<AuthProvider>();

    final userId = auth.user?.id;
    if (userId == null || userId.isEmpty) {
      return; // Not authenticated yet; UI will be handled by parent flows
    }

    await provider.loadCourses(userId);
    await provider.loadDailyContent(userId, DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Adaptive Learning',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createCourse,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
          tabs: const [
            Tab(text: 'Courses'),
            Tab(text: 'Daily Content'),
            Tab(text: 'Progress'),
          ],
        ),
      ),
      body: AppBackground(
        child: Consumer<AdaptiveLearningProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const AppLoadingScreen(
                  message: 'Loading adaptive learning data...');
            }
            final banner = Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: ClipRRect(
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
                      'Your adaptive courses update daily. Create or edit courses anytime.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            );

            return Column(
              children: [
                banner,
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCoursesTab(provider),
                      _buildDailyContentTab(provider),
                      _buildProgressTab(provider),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCoursesTab(AdaptiveLearningProvider provider) {
    if (provider.courses.isEmpty) {
      return _buildEmptyCoursesState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: provider.courses.length,
        itemBuilder: (context, index) {
          final course = provider.courses[index];
          return AnimatedCard(
            child: _buildCourseCard(course, index),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
      ),
    );
  }

  Widget _buildCourseCard(dynamic course, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _openCourseDetail(course),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _getCourseColor(course.difficulty)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Icon(
                        _getCourseIcon(course.difficulty),
                        color: _getCourseColor(course.difficulty),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.title,
                            style: ResponsiveTypography.title2(context)
                                .copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            course.description.isNotEmpty
                                ? course.description
                                : 'No description available',
                            style: ResponsiveTypography.body2(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) => _handleCourseAction(value, course),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete),
                              SizedBox(width: 8),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.schedule,
                      '${course.estimatedHours}h',
                      AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      Icons.school,
                      course.difficulty.toUpperCase(),
                      _getCourseColor(course.difficulty),
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      Icons.library_books,
                      '${course.chapters.length} chapters',
                      AppTheme.accentColor,
                    ),
                  ],
                ),
                if (course.learningObjectives.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Learning Objectives:',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.learningObjectives.take(2).join(', '),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCoursesState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school_outlined,
            size: 80,
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No Courses Yet',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first adaptive learning course to get started!',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.grey.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _createCourse,
            icon: const Icon(Icons.add),
            label: const Text('Create Course'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyContentTab(AdaptiveLearningProvider provider) {
    final today = DateTime.now();
    final todayContent = provider.getDailyContentForDate(today);
    final pendingContent = provider.getPendingContent();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Today's Content
          Text(
            'Today\'s Content',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          if (todayContent.isEmpty)
            _buildEmptyDailyContent()
          else
            ...todayContent.map((content) => _buildDailyContentCard(content)),

          const SizedBox(height: 24),

          // Pending Content
          Text(
            'Pending Content',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          if (pendingContent.isEmpty)
            _buildEmptyPendingContent()
          else
            ...pendingContent.map((content) => _buildDailyContentCard(content)),
        ],
      ),
    );
  }

  Widget _buildDailyContentCard(dynamic content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _startStudySession(content),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: content.completed
                        ? AppTheme.successColor.withValues(alpha: 0.1)
                        : AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Icon(
                    content.completed ? Icons.check_circle : Icons.play_circle,
                    color: content.completed
                        ? AppTheme.successColor
                        : AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        content.topicName,
                        style: ResponsiveTypography.title2(context)
                            .copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        content.subjectName,
                        style: ResponsiveTypography.body2(context).copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildInfoChip(
                            Icons.access_time,
                            '${content.estimatedTimeMinutes}min',
                            AppTheme.accentColor,
                          ),
                          const SizedBox(width: 8),
                          _buildInfoChip(
                            Icons.psychology,
                            'Level ${content.difficulty}',
                            _getDifficultyColor(content.difficulty),
                          ),
                          if (content.completed) ...[
                            const SizedBox(width: 8),
                            _buildInfoChip(
                              Icons.check,
                              'Completed',
                              AppTheme.successColor,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyDailyContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.today_outlined,
            size: 48,
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'No content for today',
            style: ResponsiveTypography.title2(context)
                .copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'No recommended study content for today. Check back tomorrow!',
            style: ResponsiveTypography.body2(context)
                .copyWith(color: Colors.grey.withValues(alpha: 0.7)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPendingContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 48,
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'No pending content',
            style: ResponsiveTypography.title2(context)
                .copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'All your study content is up to date!',
            style: ResponsiveTypography.body2(context)
                .copyWith(color: Colors.grey.withValues(alpha: 0.7)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProgressTab(AdaptiveLearningProvider provider) {
    final overallProgress = provider.getOverallProgress();
    final totalTopics = provider.getTotalTopicsCompleted();
    final totalStudyTime = provider.getTotalStudyTime();
    final subjectProgress = provider.getSubjectProgress();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall Progress
          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Overall Progress',
                    style: glassTextStyle(
                      ResponsiveTypography.headline2(context),
                      color: Colors.white,
                    ).copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${(overallProgress * 100).round()}%',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                            ),
                            Text(
                              'Completion Rate',
                              style:
                                  ResponsiveTypography.body2(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircularProgressIndicator(
                        value: overallProgress,
                        backgroundColor: Colors.grey.withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.primaryColor),
                        strokeWidth: 8,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Statistics
          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Study Statistics',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          'Topics Completed',
                          totalTopics.toString(),
                          Icons.check_circle,
                          AppTheme.successColor,
                        ),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          'Study Time',
                          '${totalStudyTime}min',
                          Icons.access_time,
                          AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Subject Progress
          if (subjectProgress.isNotEmpty) ...[
            AnimatedCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subject Progress',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    ...subjectProgress.entries.map((entry) =>
                        _buildSubjectProgressItem(entry.key, entry.value)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: ResponsiveTypography.caption1(context).copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSubjectProgressItem(String subject, int completed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              subject,
              style: ResponsiveTypography.body1(context)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '$completed completed',
            style: ResponsiveTypography.caption1(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  // Helper Methods
  Color _getCourseColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return AppTheme.successColor;
      case 'intermediate':
        return AppTheme.warningColor;
      case 'advanced':
        return AppTheme.errorColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  IconData _getCourseIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return Icons.school;
      case 'intermediate':
        return Icons.trending_up;
      case 'advanced':
        return Icons.psychology;
      default:
        return Icons.book;
    }
  }

  Color _getDifficultyColor(int difficulty) {
    if (difficulty <= 2) return AppTheme.successColor;
    if (difficulty <= 4) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  // Actions
  void _createCourse() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateCourseScreen(),
      ),
    );
  }

  void _openCourseDetail(dynamic course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(course: course),
      ),
    );
  }

  void _handleCourseAction(String action, dynamic course) {
    switch (action) {
      case 'edit':
        _editCourse(course);
        break;
      case 'delete':
        _deleteCourse(course);
        break;
    }
  }

  void _editCourse(dynamic course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCourseScreen(course: course),
      ),
    );
  }

  void _deleteCourse(dynamic course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete "${course.title}"?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'This will permanently delete:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...[
              '• All lessons and chapters',
              '• All flashcards and study materials',
              '• All timetables and schedules',
              '• All exams and submissions',
              '• All progress and analytics',
              '• All bookmarks and notes',
              '• All notifications',
            ].map((item) => Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 4),
                  child: Text(
                    item,
                    style: const TextStyle(fontSize: 12),
                  ),
                )),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.red, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone!',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              // Show progress indicator
              if (context.mounted) {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Deleting course and all related data...'),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              try {
                await context
                    .read<AdaptiveLearningProvider>()
                    .deleteCourse(course.id);

                if (context.mounted) {
                  Navigator.of(context).pop(); // Close progress dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '✅ "${course.title}" and all related data deleted successfully'),
                      backgroundColor: AppTheme.successColor,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.of(context).pop(); // Close progress dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting course: $e'),
                      backgroundColor: AppTheme.errorColor,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
  }

  void _startStudySession(dynamic content) {
    if (content.completed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This content has already been completed'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final userId = auth.user?.id;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to start a study session'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Start session in provider and navigate to the interactive study screen
    final adaptive = context.read<AdaptiveLearningProvider>();
    adaptive
        .startStudySession(userId: userId, dailyContentId: content.id)
        .then((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DailyStudyScreen(dailyContent: content),
        ),
      );
    });
  }
}
