// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/glass_card.dart';

class GamificationScreen extends StatefulWidget {
  const GamificationScreen({super.key});

  @override
  State<GamificationScreen> createState() => _GamificationScreenState();
}

class _GamificationScreenState extends State<GamificationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGamificationData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadGamificationData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final gamificationProvider =
        Provider.of<GamificationProvider>(context, listen: false);
    if (authProvider.user != null) {
      await gamificationProvider.loadUserProgress(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gamification',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.leaderboard),
            onPressed: _showLeaderboard,
            tooltip: 'Leaderboard',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'Profile'),
            Tab(icon: Icon(Icons.star), text: 'Achievements'),
            Tab(icon: Icon(Icons.emoji_events), text: 'Rewards'),
            Tab(icon: Icon(Icons.trending_up), text: 'Progress'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildProfileTab(),
            _buildAchievementsTab(),
            _buildRewardsTab(),
            _buildProgressTab(),
            _buildSettingsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    return Consumer<GamificationProvider>(
      builder: (context, gamificationProvider, child) {
        if (gamificationProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final userProgress = gamificationProvider.userProgress;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildUserProfileCard(userProgress),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildLevelProgressCard(userProgress),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildStatsCard(userProgress),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAchievementsTab() {
    return Consumer<GamificationProvider>(
      builder: (context, gamificationProvider, child) {
        if (gamificationProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final achievements = gamificationProvider.achievements;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildAchievementOverviewCard(gamificationProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildRecentAchievementsCard(achievements),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildAllAchievementsCard(achievements),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRewardsTab() {
    return Consumer<GamificationProvider>(
      builder: (context, gamificationProvider, child) {
        if (gamificationProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final rewards = gamificationProvider.rewards;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildRewardsOverviewCard(gamificationProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildAvailableRewardsCard(rewards),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildRedeemedRewardsCard(rewards),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressTab() {
    return Consumer<GamificationProvider>(
      builder: (context, gamificationProvider, child) {
        if (gamificationProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildProgressOverviewCard(gamificationProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 1,
                child: _buildStreakCard(gamificationProvider),
              ),
              const SizedBox(height: 16),
              AnimatedListCard(
                index: 2,
                child: _buildGoalsCard(gamificationProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildGamificationSettingsCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildNotificationSettingsCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 2,
            child: _buildPrivacySettingsCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfileCard(Map<String, dynamic> userProgress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar and Level
            Row(
              children: [
                // Avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Colors.blue,
                        Colors.purple,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${userProgress['level']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 20),

                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userProgress['username'],
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        'Level ${userProgress['level']} ${userProgress['title']}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${userProgress['totalXP']} XP',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // XP Progress
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Progress to Level ${userProgress['level'] + 1}'),
                    Text(
                        '${userProgress['currentXP']}/${userProgress['nextLevelXP']} XP'),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value:
                      userProgress['currentXP'] / userProgress['nextLevelXP'],
                  backgroundColor: Colors.grey.shade300,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelProgressCard(Map<String, dynamic> userProgress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Level Progress',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildLevelStat('Current Level', '${userProgress['level']}',
                    Icons.star, Colors.blue),
                _buildLevelStat('Total XP', '${userProgress['totalXP']}',
                    Icons.emoji_events, Colors.orange),
                _buildLevelStat('Streak', '${userProgress['streak']} days',
                    Icons.local_fire_department, Colors.red),
                _buildLevelStat('Rank', '#${userProgress['rank']}',
                    Icons.leaderboard, Colors.purple),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(Map<String, dynamic> userProgress) {
    final stats = userProgress['stats'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Stats',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildStatItem('Study Sessions', '${stats['studySessions']}',
                Icons.school, Colors.blue),
            _buildStatItem('Flashcards Reviewed',
                '${stats['flashcardsReviewed']}', Icons.quiz, Colors.green),
            _buildStatItem('Exams Taken', '${stats['examsTaken']}',
                Icons.assignment, Colors.orange),
            _buildStatItem('Battles Won', '${stats['battlesWon']}',
                Icons.sports_esports, Colors.red),
            _buildStatItem(
                'Achievements Unlocked',
                '${stats['achievementsUnlocked']}',
                Icons.emoji_events,
                Colors.purple),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementOverviewCard(GamificationProvider provider) {
    final overview = provider.getAchievementOverview();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Achievement Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildAchievementStat('Unlocked', '${overview['unlocked']}',
                    Icons.check_circle, Colors.green),
                _buildAchievementStat('In Progress',
                    '${overview['inProgress']}', Icons.pending, Colors.orange),
                _buildAchievementStat(
                    'Locked', '${overview['locked']}', Icons.lock, Colors.grey),
                _buildAchievementStat('Total', '${overview['total']}',
                    Icons.emoji_events, Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAchievementsCard(List<Map<String, dynamic>> achievements) {
    final recentAchievements =
        achievements.where((a) => a['isUnlocked']).take(3).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Achievements',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...recentAchievements.map((achievement) {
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
                      '+${achievement['xpReward']} XP',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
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

  Widget _buildAllAchievementsCard(List<Map<String, dynamic>> achievements) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'All Achievements',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...achievements.map((achievement) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: achievement['isUnlocked']
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: achievement['isUnlocked']
                        ? Colors.green.withValues(alpha: 0.3)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      achievement['isUnlocked']
                          ? Icons.check_circle
                          : Icons.lock,
                      color: achievement['isUnlocked']
                          ? Colors.green
                          : Colors.grey,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            achievement['title'],
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: achievement['isUnlocked']
                                  ? null
                                  : Colors.grey,
                            ),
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
                    if (achievement['isUnlocked'])
                      Text(
                        '+${achievement['xpReward']} XP',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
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

  Widget _buildRewardsOverviewCard(GamificationProvider provider) {
    final overview = provider.getRewardsOverview();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rewards Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRewardStat('Available', '${overview['available']}',
                    Icons.card_giftcard, Colors.green),
                _buildRewardStat('Redeemed', '${overview['redeemed']}',
                    Icons.check_circle, Colors.blue),
                _buildRewardStat('Points', '${overview['points']}', Icons.stars,
                    Colors.orange),
                _buildRewardStat('Total', '${overview['total']}',
                    Icons.inventory, Colors.purple),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableRewardsCard(List<Map<String, dynamic>> rewards) {
    final availableRewards = rewards.where((r) => !r['isRedeemed']).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available Rewards',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...availableRewards.map((reward) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getRewardIcon(reward['type']),
                      color: Colors.blue,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reward['title'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            reward['description'],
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
                    Column(
                      children: [
                        Text(
                          '${reward['points']} pts',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _redeemReward(reward),
                          child: const Text('Redeem'),
                        ),
                      ],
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

  Widget _buildRedeemedRewardsCard(List<Map<String, dynamic>> rewards) {
    final redeemedRewards = rewards.where((r) => r['isRedeemed']).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Redeemed Rewards',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...redeemedRewards.map((reward) {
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
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reward['title'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Redeemed on ${reward['redeemedDate']}',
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
                      '${reward['points']} pts',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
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

  Widget _buildProgressOverviewCard(GamificationProvider provider) {
    final progress = provider.getProgressOverview();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildProgressItem('Study Time', '${progress['studyTime']} hours',
                0.8, Colors.blue),
            _buildProgressItem('Flashcards',
                '${progress['flashcards']} reviewed', 0.6, Colors.green),
            _buildProgressItem(
                'Exams', '${progress['exams']} taken', 0.4, Colors.orange),
            _buildProgressItem(
                'Battles', '${progress['battles']} won', 0.7, Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard(GamificationProvider provider) {
    final streak = provider.getStreakInfo();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Streak',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.local_fire_department,
                    color: Colors.red, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${streak['current']} days',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                      ),
                      Text(
                        'Current streak',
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${streak['longest']} days',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    Text(
                      'Longest streak',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsCard(GamificationProvider provider) {
    final goals = provider.getGoals();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Goals',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...goals.map((goal) {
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
                    const Icon(Icons.flag, color: Colors.purple, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal['title'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${goal['current']}/${goal['target']} ${goal['unit']}',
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
                      '${(goal['current'] / goal['target'] * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.purple,
                        fontWeight: FontWeight.bold,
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

  Widget _buildGamificationSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gamification Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSettingItem('Enable Gamification', true, Icons.games),
            _buildSettingItem(
                'Show XP Notifications', true, Icons.notifications),
            _buildSettingItem(
                'Show Achievement Popups', true, Icons.emoji_events),
            _buildSettingItem(
                'Show Level Up Animations', true, Icons.celebration),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notification Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSettingItem(
                'Achievement Notifications', true, Icons.emoji_events),
            _buildSettingItem('Level Up Notifications', true, Icons.star),
            _buildSettingItem(
                'Streak Reminders', true, Icons.local_fire_department),
            _buildSettingItem(
                'Reward Notifications', true, Icons.card_giftcard),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacySettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Privacy Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSettingItem('Show on Leaderboard', true, Icons.leaderboard),
            _buildSettingItem('Share Achievements', true, Icons.share),
            _buildSettingItem('Show Progress to Friends', true, Icons.people),
            _buildSettingItem('Allow Friend Requests', true, Icons.person_add),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelStat(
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

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label),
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

  Widget _buildAchievementStat(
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

  Widget _buildRewardStat(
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

  Widget _buildProgressItem(
      String label, String value, double progress, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(String title, bool enabled, IconData icon) {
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
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Switch(
            value: enabled,
            onChanged: (value) => _toggleSetting(title, value),
            activeThumbColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  IconData _getRewardIcon(String type) {
    switch (type.toLowerCase()) {
      case 'badge':
        return Icons.emoji_events;
      case 'title':
        return Icons.star;
      case 'avatar':
        return Icons.person;
      case 'theme':
        return Icons.palette;
      default:
        return Icons.card_giftcard;
    }
  }

  void _showLeaderboard() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Opening leaderboard...'),
      ),
    );
  }

  void _redeemReward(Map<String, dynamic> reward) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Redeeming reward: ${reward['title']}'),
      ),
    );
  }

  void _toggleSetting(String setting, bool value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$setting ${value ? 'enabled' : 'disabled'}'),
      ),
    );
  }
}
