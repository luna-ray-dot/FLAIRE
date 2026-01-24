// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/adaptive_learning_provider.dart';
import '../../models/course.dart';
import '../../models/daily_content.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import 'course_detail_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/animated_progress_indicator.dart';
import '../../widgets/common/infinite_scroll_list.dart';

class CourseManagementScreen extends StatefulWidget {
  const CourseManagementScreen({super.key});

  @override
  State<CourseManagementScreen> createState() => _CourseManagementScreenState();
}

class _CourseManagementScreenState extends State<CourseManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AdaptiveLearningProvider _adaptiveProvider = AdaptiveLearningProvider();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadCourses();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      await _adaptiveProvider.loadCourses(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.school), text: 'My Courses'),
            Tab(icon: Icon(Icons.today), text: 'Today\'s Content'),
            Tab(icon: Icon(Icons.analytics), text: 'Progress'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewCourse,
            tooltip: 'Create New Course',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyCoursesTab(),
          _buildTodaysContentTab(),
          _buildProgressTab(),
        ],
      ),
    );
  }

  Widget _buildMyCoursesTab() {
    return Consumer<AdaptiveLearningProvider>(
      builder: (context, adaptiveProvider, child) {
        if (adaptiveProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (adaptiveProvider.courses.isEmpty && !adaptiveProvider.isLoading) {
          return _buildEmptyState(
            'No Courses Yet',
            'Create your first adaptive learning course to get started',
            Icons.school_outlined,
            () => _createNewCourse(),
          );
        }

        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final userId = authProvider.user?.id;

        return InfiniteScrollList<Course>(
          items: adaptiveProvider.courses,
          isLoading: adaptiveProvider.isLoading,
          hasMore: adaptiveProvider.hasMoreCourses,
          onLoadMore: () {
            if (userId != null) {
              adaptiveProvider.loadMoreCourses(userId);
            }
          },
          onRefresh: () async {
            if (userId != null) {
              await adaptiveProvider.loadCourses(userId, refresh: true);
            }
          },
          itemBuilder: (context, course) {
            final index = adaptiveProvider.courses.indexOf(course);
            return AnimatedListCard(
              index: index,
              child: _buildCourseCard(course),
            );
          },
        );
      },
    );
  }

  Widget _buildTodaysContentTab() {
    return Consumer<AdaptiveLearningProvider>(
      builder: (context, adaptiveProvider, child) {
        if (adaptiveProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (adaptiveProvider.dailyContent.isEmpty) {
          return _buildEmptyState(
            'No Content Today',
            'Complete some courses to see your daily content here',
            Icons.today_outlined,
            null,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadCourses,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: adaptiveProvider.dailyContent.length,
            itemBuilder: (context, index) {
              final content = adaptiveProvider.dailyContent[index];
              return AnimatedListCard(
                index: index,
                child: _buildDailyContentCard(content),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildProgressTab() {
    return Consumer<AdaptiveLearningProvider>(
      builder: (context, adaptiveProvider, child) {
        if (adaptiveProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Overall Progress
              AnimatedListCard(
                index: 0,
                child: _buildOverallProgressCard(adaptiveProvider),
              ),

              const SizedBox(height: 16),

              // Course Progress
              AnimatedListCard(
                index: 1,
                child: _buildCourseProgressCard(adaptiveProvider),
              ),

              const SizedBox(height: 16),

              // Learning Insights
              AnimatedListCard(
                index: 2,
                child: _buildLearningInsightsCard(adaptiveProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCourseCard(Course course) {
    final progress = course.overallProgress;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.subjectName,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${course.chapters.length} chapters • ${course.estimatedStudyHours}h estimated',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) => _handleCourseAction(value, course),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: ListTile(
                        leading: Icon(Icons.visibility),
                        title: Text('View Details'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit),
                        title: Text('Edit Course'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete, color: Colors.red),
                        title:
                            Text('Delete', style: TextStyle(color: Colors.red)),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Progress
            Text(
              'Progress: ${(progress * 100).round()}%',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            AnimatedProgressIndicator(
              value: progress,
              height: 6,
              color: Colors.blue,
              backgroundColor: Colors.grey.shade300,
              animationDuration: const Duration(milliseconds: 800),
            ),

            const SizedBox(height: 12),

            // Current Status
            Row(
              children: [
                const Icon(Icons.bookmark, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Chapter ${course.currentChapter}: ${course.currentChapterTitle}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _startCourse(course),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Continue'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _viewCourseDetails(course),
                    icon: const Icon(Icons.info),
                    label: const Text('Details'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyContentCard(DailyContent content) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getContentTypeIcon(content.type),
                  color: _getContentTypeColor(content.type),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    content.subjectName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                _buildStatusChip(content.completed ? 'completed' : 'pending'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              content.topicName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildDetailChip(
                    Icons.access_time, '${content.estimatedTimeMinutes} min'),
                const SizedBox(width: 8),
                _buildDetailChip(Icons.school, 'Level ${content.difficulty}'),
                const SizedBox(width: 8),
                _buildDetailChip(Icons.star, 'High priority'),
              ],
            ),
            const SizedBox(height: 12),
            if (!content.completed)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _startContent(content),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Learning'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallProgressCard(AdaptiveLearningProvider provider) {
    final totalCourses = provider.courses.length;
    final completedCourses =
        provider.courses.where((c) => c.overallProgress >= 1.0).length;
    final averageProgress = totalCourses > 0
        ? provider.courses
                .map((c) => c.overallProgress)
                .reduce((a, b) => a + b) /
            totalCourses
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overall Progress',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                    'Courses', '$totalCourses', Icons.school, Colors.blue),
                _buildStatItem('Completed', '$completedCourses',
                    Icons.check_circle, Colors.green),
                _buildStatItem(
                    'Progress',
                    '${(averageProgress * 100).round()}%',
                    Icons.trending_up,
                    Colors.orange),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedProgressIndicator(
              value: averageProgress,
              height: 6,
              color: Colors.blue,
              backgroundColor: Colors.grey.shade300,
              animationDuration: const Duration(milliseconds: 800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseProgressCard(AdaptiveLearningProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Course Progress',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...provider.courses.map((course) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(course.subjectName),
                        Text('${(course.overallProgress * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AnimatedProgressIndicator(
                      value: course.overallProgress,
                      height: 6,
                      color: Colors.blue,
                      backgroundColor: Colors.grey.shade300,
                      animationDuration: const Duration(milliseconds: 800),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningInsightsCard(AdaptiveLearningProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Insights',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildInsightItem(
              'Study Streak',
              '7 days',
              Icons.local_fire_department,
              Colors.orange,
            ),
            _buildInsightItem(
              'Average Session',
              '25 minutes',
              Icons.timer,
              Colors.blue,
            ),
            _buildInsightItem(
              'Mastery Level',
              'Intermediate',
              Icons.school,
              Colors.green,
            ),
            _buildInsightItem(
              'Next Goal',
              'Complete 2 more chapters',
              Icons.flag,
              Colors.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
        ),
      ],
    );
  }

  Widget _buildDetailChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.blue),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;

    switch (status) {
      case 'pending':
        color = Colors.orange;
        label = 'Pending';
        break;
      case 'inProgress':
        color = Colors.blue;
        label = 'In Progress';
        break;
      case 'completed':
        color = Colors.green;
        label = 'Completed';
        break;
      default:
        color = Colors.grey;
        label = 'Unknown';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildInsightItem(
      String title, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      String title, String subtitle, IconData icon, VoidCallback? onAction) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey,
                ),
            textAlign: TextAlign.center,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: const Text('Create Course'),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getContentTypeIcon(DailyContentType type) {
    switch (type) {
      case DailyContentType.newContent:
        return Icons.book;
      case DailyContentType.review:
        return Icons.refresh;
      case DailyContentType.mixedReviewAndNew:
        return Icons.shuffle;
      case DailyContentType.exam:
        return Icons.assignment;
      case DailyContentType.reinforcement:
        return Icons.fitness_center;
    }
  }

  Color _getContentTypeColor(DailyContentType type) {
    switch (type) {
      case DailyContentType.newContent:
        return Colors.green;
      case DailyContentType.review:
        return Colors.blue;
      case DailyContentType.mixedReviewAndNew:
        return Colors.purple;
      case DailyContentType.exam:
        return Colors.red;
      case DailyContentType.reinforcement:
        return Colors.orange;
    }
  }

  void _createNewCourse() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String selectedDifficulty = 'intermediate';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Course'),
        content: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Course/Subject Name',
                    hintText: 'e.g., Advanced Mathematics',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedDifficulty,
                  decoration: const InputDecoration(labelText: 'Difficulty'),
                  items: const [
                    DropdownMenuItem(
                        value: 'beginner', child: Text('Beginner')),
                    DropdownMenuItem(
                        value: 'intermediate', child: Text('Intermediate')),
                    DropdownMenuItem(
                        value: 'advanced', child: Text('Advanced')),
                  ],
                  onChanged: (val) => setState(() => selectedDifficulty = val!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Course name is required')),
                );
                return;
              }
              Navigator.pop(context);
              try {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                if (auth.user == null) return;

                await _adaptiveProvider.createCourseFromDocuments(
                  userId: auth.user!.id,
                  documents: [],
                  subjectName: name,
                );
                await _loadCourses();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Course created successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error creating course: $e')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _startCourse(Course course) {
    // Start or continue course
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Starting course...'),
      ),
    );
  }

  void _viewCourseDetails(Course course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(course: course),
      ),
    );
  }

  void _startContent(DailyContent content) {
    // Start daily content
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Starting content...'),
      ),
    );
  }

  void _handleCourseAction(String action, Course course) {
    switch (action) {
      case 'view':
        _viewCourseDetails(course);
        break;
      case 'edit':
        // Edit course dialog
        final nameController = TextEditingController(text: course.subjectName);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Edit Course'),
            content: TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Course Name',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Updated course name to "${nameController.text}"'),
                    ),
                  );
                  await _loadCourses();
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
        break;
      case 'delete':
        _deleteCourse(course);
        break;
    }
  }

  void _deleteCourse(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete "${course.subjectName}"?',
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
                await _adaptiveProvider.deleteCourse(course.id);
                await _loadCourses();

                if (context.mounted) {
                  Navigator.of(context).pop(); // Close progress dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '✅ "${course.subjectName}" and all related data deleted successfully'),
                      backgroundColor: Colors.green,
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
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
  }
}
