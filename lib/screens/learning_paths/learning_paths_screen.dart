// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/learning_paths_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import 'create_learning_path_screen.dart';
import '../ai/learning_path_detail_screen.dart';
import '../../config/responsive_typography.dart';
import '../../models/ai_insights.dart';

class LearningPathsScreen extends StatefulWidget {
  const LearningPathsScreen({super.key});

  @override
  State<LearningPathsScreen> createState() => _LearningPathsScreenState();
}

class _LearningPathsScreenState extends State<LearningPathsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final LearningPathsProvider _learningPathsProvider = LearningPathsProvider();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadLearningPaths();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadLearningPaths() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      await _learningPathsProvider.loadLearningPaths(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Learning Paths',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createLearningPath,
            tooltip: 'Create Learning Path',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.explore), text: 'Discover'),
            Tab(icon: Icon(Icons.person), text: 'My Paths'),
            Tab(icon: Icon(Icons.trending_up), text: 'Progress'),
            Tab(icon: Icon(Icons.school), text: 'Curriculum'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDiscoverTab(),
          _buildMyPathsTab(),
          _buildProgressTab(),
          _buildCurriculumTab(),
        ],
      ),
    );
  }

  Widget _buildDiscoverTab() {
    return Consumer<LearningPathsProvider>(
      builder: (context, learningPathsProvider, child) {
        if (learningPathsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Frosted context banner to exercise dart:ui
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      'Discover curated paths tailored to your interests.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
              AnimatedListCard(
                index: 0,
                child: _buildFeaturedPathsCard(learningPathsProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildPopularPathsCard(learningPathsProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildRecommendedPathsCard(learningPathsProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMyPathsTab() {
    return Consumer<LearningPathsProvider>(
      builder: (context, learningPathsProvider, child) {
        if (learningPathsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final myPaths = learningPathsProvider.myPaths;

        if (myPaths.isEmpty) {
          return _buildEmptyState(
            'No Learning Paths Yet',
            'Start your learning journey by creating or joining a learning path',
            Icons.school_outlined,
            () => _createLearningPath(),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadLearningPaths,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myPaths.length,
            itemBuilder: (context, index) {
              final path = myPaths[index];
              return AnimatedListCard(
                index: index,
                child: _buildLearningPathCard(path),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildProgressTab() {
    return Consumer<LearningPathsProvider>(
      builder: (context, learningPathsProvider, child) {
        if (learningPathsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildProgressOverviewCard(learningPathsProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildAchievementsCard(learningPathsProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildNextStepsCard(learningPathsProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCurriculumTab() {
    return Consumer<LearningPathsProvider>(
      builder: (context, learningPathsProvider, child) {
        if (learningPathsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildCurriculumBuilderCard(),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildSubjectPathsCard(learningPathsProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildSkillPathsCard(learningPathsProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeaturedPathsCard(LearningPathsProvider provider) {
    final featuredPaths = provider.featuredPaths;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Featured Learning Paths',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: featuredPaths.length,
                itemBuilder: (context, index) {
                  final path = featuredPaths[index];
                  return Container(
                    width: 280,
                    margin: const EdgeInsets.only(right: 16),
                    child: _buildFeaturedPathItem(path),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularPathsCard(LearningPathsProvider provider) {
    final popularPaths = provider.popularPaths;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Popular Learning Paths',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...popularPaths.map((path) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: _buildPopularPathItem(path),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedPathsCard(LearningPathsProvider provider) {
    final recommendedPaths = provider.recommendedPaths;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recommended for You',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...recommendedPaths.map((path) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: _buildRecommendedPathItem(path),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningPathCard(Map<String, dynamic> path) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Path Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color:
                        _getPathColor(path['subject']).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getPathIcon(path['subject']),
                    color: _getPathColor(path['subject']),
                    size: 24,
                  ),
                ),

                const SizedBox(width: 16),

                // Title and Subject
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        path['title'],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      Text(
                        path['subject'],
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: _getPathColor(path['subject']),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),

                // Progress
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${path['progress']}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Description
            Text(
              path['description'],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 12),

            // Progress Bar
            LinearProgressIndicator(
              value: path['progress'] / 100,
              backgroundColor: Colors.grey.shade300,
              valueColor:
                  AlwaysStoppedAnimation<Color>(_getPathColor(path['subject'])),
            ),

            const SizedBox(height: 12),

            // Metadata
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  '${path['duration']} hours',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.people,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  '${path['enrolled']} enrolled',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                const Spacer(),
                Text(
                  path['level'],
                  style: TextStyle(
                    color: _getLevelColor(path['level']),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openLearningPath(path),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Continue Learning'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedPathItem(Map<String, dynamic> path) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Featured Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'FEATURED',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Title
            Text(
              path['title'],
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8),

            // Subject
            Text(
              path['subject'],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _getPathColor(path['subject']),
                    fontWeight: FontWeight.w500,
                  ),
            ),

            const SizedBox(height: 8),

            // Description
            Text(
              path['description'],
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),

            const Spacer(),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _openLearningPath(path),
                child: const Text('Start Learning'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularPathItem(Map<String, dynamic> path) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getPathColor(path['subject']).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getPathIcon(path['subject']),
              color: _getPathColor(path['subject']),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  path['title'],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${path['enrolled']} enrolled • ${path['duration']} hours',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () => _openLearningPath(path),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedPathItem(Map<String, dynamic> path) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.recommend,
              color: Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  path['title'],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Recommended based on your interests',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () => _openLearningPath(path),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressOverviewCard(LearningPathsProvider provider) {
    final progress = provider.getProgressOverview();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Progress',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildProgressStat(
                    'Paths Started',
                    '${progress['pathsStarted']}',
                    Icons.play_arrow,
                    Colors.blue),
                _buildProgressStat(
                    'Paths Completed',
                    '${progress['pathsCompleted']}',
                    Icons.check_circle,
                    Colors.green),
                _buildProgressStat(
                    'Hours Learned',
                    '${progress['hoursLearned']}',
                    Icons.schedule,
                    Colors.orange),
                _buildProgressStat('Skills Gained',
                    '${progress['skillsGained']}', Icons.star, Colors.purple),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsCard(LearningPathsProvider provider) {
    final achievements = provider.getRecentAchievements();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Achievements',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...achievements.map((achievement) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events,
                        color: Colors.amber, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            achievement['title'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            achievement['description'],
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      achievement['date'],
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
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

  Widget _buildNextStepsCard(LearningPathsProvider provider) {
    final nextSteps = provider.getNextSteps();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Next Steps',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...nextSteps.map((step) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.green.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.arrow_forward,
                        color: Colors.green, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        step,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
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

  Widget _buildCurriculumBuilderCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Curriculum Builder',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Create personalized learning paths tailored to your goals and learning style',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _createLearningPath,
                icon: const Icon(Icons.add),
                label: const Text('Build Curriculum'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectPathsCard(LearningPathsProvider provider) {
    final subjectPaths = provider.subjectPaths;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Subject-Based Paths',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...subjectPaths.map((subject) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getPathColor(subject['name'])
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _getPathIcon(subject['name']),
                        color: _getPathColor(subject['name']),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subject['name'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${subject['paths']} paths available',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 16),
                      onPressed: () => _viewSubjectPaths(subject['name']),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillPathsCard(LearningPathsProvider provider) {
    final skillPaths = provider.skillPaths;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Skill-Based Paths',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...skillPaths.map((skill) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.purple.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.purple, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            skill['name'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            skill['description'],
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 16),
                      onPressed: () => _viewSkillPaths(skill['name']),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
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
              label: const Text('Create Learning Path'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressStat(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 18,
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
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Color _getPathColor(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
        return Colors.blue;
      case 'physics':
        return Colors.green;
      case 'chemistry':
        return Colors.orange;
      case 'biology':
        return Colors.purple;
      case 'computer science':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getPathIcon(String subject) {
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

  Color _getLevelColor(String level) {
    switch (level.toLowerCase()) {
      case 'beginner':
        return Colors.green;
      case 'intermediate':
        return Colors.orange;
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _createLearningPath() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateLearningPathScreen(),
      ),
    );
  }

  void _openLearningPath(Map<String, dynamic> path) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            LearningPathDetailScreen(path: LearningPath.fromMap(path)),
      ),
    );
  }

  void _viewSubjectPaths(String subject) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Viewing paths for $subject'),
      ),
    );
  }

  void _viewSkillPaths(String skill) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Viewing paths for $skill'),
      ),
    );
  }
}
