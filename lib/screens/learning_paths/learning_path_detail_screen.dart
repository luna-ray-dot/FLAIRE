// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/learning_paths_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';

class LearningPathDetailScreen extends StatefulWidget {
  const LearningPathDetailScreen({
    super.key,
    required this.path,
  });
  final Map<String, dynamic> path;

  @override
  State<LearningPathDetailScreen> createState() =>
      _LearningPathDetailScreenState();
}

class _LearningPathDetailScreenState extends State<LearningPathDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isEnrolled = false;
  bool _isLoading = false;
  double _progress = 0.0;
  int _completedSteps = 0;
  int _totalSteps = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEnrollmentStatus();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Load enrollment status and progress from Firestore
  Future<void> _loadEnrollmentStatus() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) {
      setState(() {
        _isEnrolled = false;
        _progress = 0.0;
      });
      return;
    }

    try {
      final pathId = widget.path['id'] as String?;
      if (pathId == null) {
        Logger.error('Learning path ID is null');
        return;
      }

      // Load enrollment document
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.id)
          .collection('enrolled_paths')
          .doc(pathId)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data();

        // Calculate progress from completed steps
        final completedSteps = (data?['completed_steps'] as List?)?.length ?? 0;
        final totalSteps = _getTotalSteps();
        final progress = totalSteps > 0 ? completedSteps / totalSteps : 0.0;

        setState(() {
          _isEnrolled = true;
          _completedSteps = completedSteps;
          _totalSteps = totalSteps;
          _progress = progress;
        });

        Logger.info(
            'Loaded enrollment: ${(progress * 100).toStringAsFixed(0)}% complete');
      } else if (mounted) {
        setState(() {
          _isEnrolled = false;
          _progress = 0.0;
          _completedSteps = 0;
          _totalSteps = _getTotalSteps();
        });
      }
    } catch (e) {
      Logger.error('Error loading enrollment status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading progress: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Get total number of steps in the learning path
  int _getTotalSteps() {
    final steps = widget.path['steps'] as List?;
    if (steps != null && steps.isNotEmpty) {
      return steps.length;
    }

    // Fallback: count modules and their items
    final modules = widget.path['modules'] as List?;
    if (modules != null) {
      int count = 0;
      for (var module in modules) {
        final items = (module as Map<String, dynamic>?)?['items'] as List?;
        count += items?.length ?? 1;
      }
      return count > 0 ? count : 10; // Default to 10 if no data
    }

    return 10; // Default fallback
  }

  /// Enroll user in the learning path
  Future<void> _enrollInPath() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to enroll')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final pathId = widget.path['id'] as String?;
      if (pathId == null) throw Exception('Path ID is required');

      // Create enrollment document
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.id)
          .collection('enrolled_paths')
          .doc(pathId)
          .set({
        'path_id': pathId,
        'path_title': widget.path['title'] ?? 'Untitled Path',
        'enrolled_at': FieldValue.serverTimestamp(),
        'completed_steps': [],
        'last_accessed': FieldValue.serverTimestamp(),
        'progress': 0.0,
      });

      // Also use the provider for any additional logic
      try {
        final learningPathProvider = context.read<LearningPathsProvider>();
        await learningPathProvider.joinLearningPath(pathId, currentUser.id);
      } catch (providerError) {
        Logger.warning(
            'Provider enrollment failed (non-critical): $providerError');
      }

      // Reload enrollment status to update UI
      await _loadEnrollmentStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully enrolled!'),
            backgroundColor: Colors.green,
          ),
        );
      }

      Logger.info('User enrolled in learning path: $pathId');
    } catch (e) {
      Logger.error('Error enrolling in learning path: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enrolling: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            _buildSliverAppBar(),
            _buildSliverTabBar(),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(),
            _buildStepsTab(),
            _buildProgressTab(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppTheme.primaryColor,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          widget.path['title'] ?? 'Learning Path',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        background: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor,
                AppTheme.primaryColor.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -50,
                child: Icon(
                  _getSubjectIcon(widget.path['subject'] ?? ''),
                  size: 200,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingM,
                        vertical: AppTheme.spacingS,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      ),
                      child: Text(
                        widget.path['subject'] ?? 'Subject',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingM,
                        vertical: AppTheme.spacingS,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      ),
                      child: Text(
                        widget.path['level'] ?? 'Level',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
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
    );
  }

  Widget _buildSliverTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverTabBarDelegate(
        TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryColor,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Steps'),
            Tab(text: 'Progress'),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDescriptionCard(),
          const SizedBox(height: AppTheme.spacingL),
          _buildStatsCard(),
          const SizedBox(height: AppTheme.spacingL),
          _buildRequirementsCard(),
        ],
      ),
    );
  }

  Widget _buildStepsTab() {
    final steps = widget.path['steps'] as List<dynamic>? ?? [];

    if (steps.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.list_alt,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'No steps available yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Steps will be added by the instructor',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[500],
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        return _buildStepCard(step, index + 1);
      },
    );
  }

  Widget _buildProgressTab() {
    if (!_isEnrolled) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.track_changes,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Enroll to track progress',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Join this learning path to see your progress',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[500],
                  ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressOverview(),
          const SizedBox(height: AppTheme.spacingL),
          _buildProgressChart(),
          const SizedBox(height: AppTheme.spacingL),
          _buildAchievementsCard(),
        ],
      ),
    );
  }

  Widget _buildDescriptionCard() {
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: ResponsiveTypography.headline2(context).copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            widget.path['description'] ?? 'No description available',
            style: ResponsiveTypography.body1(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistics',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Duration',
                    '${widget.path['estimatedDuration'] ?? 0} days',
                    Icons.schedule,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Enrolled',
                    '${widget.path['enrolledCount'] ?? 0}',
                    Icons.people,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Rating',
                    '${widget.path['rating'] ?? 0.0}',
                    Icons.star,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppTheme.primaryColor,
          size: 32,
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildRequirementsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Requirements',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            const Text('• Basic understanding of the subject'),
            const Text('• Commitment to complete the learning path'),
            const Text('• Regular study time allocation'),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard(Map<String, dynamic> step, int stepNumber) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryColor,
          child: Text(
            '$stepNumber',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          step['title'] ?? 'Step $stepNumber',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          step['description'] ?? 'No description available',
        ),
        trailing: Icon(
          Icons.check_circle_outline,
          color: Colors.grey[400],
        ),
      ),
    );
  }

  Widget _buildProgressOverview() {
    final progressPercent = (_progress * 100).toInt();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.grey[300],
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$progressPercent% Complete',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  '$_completedSteps / $_totalSteps steps',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Progress',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: const Center(
                child: Text('Progress chart will be displayed here'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Achievements',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            const Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: Colors.amber,
                  size: 32,
                ),
                SizedBox(width: AppTheme.spacingM),
                Text('First Step Completed'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: _isEnrolled
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        // Navigate to next step
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: const BorderSide(color: AppTheme.primaryColor),
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('Continue Learning'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        // Show progress
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('View Progress'),
                    ),
                  ),
                ],
              )
            : LoadingButton(
                onPressed: _isLoading ? null : _enrollInPath,
                isLoading: _isLoading,
                text: 'Enroll in Learning Path',
                backgroundColor: AppTheme.primaryColor,
                fullWidth: true,
              ),
      ),
    );
  }

  IconData _getSubjectIcon(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
        return Icons.calculate;
      case 'physics':
        return Icons.science;
      case 'chemistry':
        return Icons.biotech;
      case 'biology':
        return Icons.eco;
      case 'computer science':
        return Icons.computer;
      default:
        return Icons.school;
    }
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverTabBarDelegate(this._tabBar);
  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}
