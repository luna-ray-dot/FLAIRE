import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/achievement.dart';
import '../../providers/achievement_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/profile/profile_badge_widget.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';

/// Screen showing all badges (earned and locked) with filtering options
class BadgeCollectionScreen extends StatefulWidget {
  const BadgeCollectionScreen({super.key});

  @override
  State<BadgeCollectionScreen> createState() => _BadgeCollectionScreenState();
}

class _BadgeCollectionScreenState extends State<BadgeCollectionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedCategory = 'all';
  String _sortBy = 'recent'; // recent, difficulty, progress

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAchievements();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAchievements() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final achievementProvider =
        Provider.of<AchievementProvider>(context, listen: false);

    if (authProvider.user != null) {
      await achievementProvider.loadUserAchievements(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Badge Collection'),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() => _sortBy = value);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'recent',
                child: Text('Most Recent'),
              ),
              const PopupMenuItem(
                value: 'difficulty',
                child: Text('By Difficulty'),
              ),
              const PopupMenuItem(
                value: 'progress',
                child: Text('By Progress'),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Earned', icon: Icon(Icons.stars)),
            Tab(text: 'Locked', icon: Icon(Icons.lock)),
          ],
        ),
      ),
      body: Consumer<AchievementProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final earnedBadges = _filterAndSort(provider.earnedAchievements);
          final lockedBadges = _filterAndSort(provider.lockedAchievements);

          return Column(
            children: [
              // Stats header
              _buildStatsHeader(earnedBadges.length, lockedBadges.length),

              // Category filter
              _buildCategoryFilter(),

              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBadgeGrid(earnedBadges, isLocked: false),
                    _buildBadgeGrid(lockedBadges, isLocked: true),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsHeader(int earned, int locked) {
    final total = earned + locked;
    final percentage = total > 0 ? ((earned / total) * 100).toInt() : 0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.8),
            AppTheme.primaryColor,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Earned', '$earned', Icons.emoji_events),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildStatItem('Locked', '$locked', Icons.lock),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildStatItem('Complete', '$percentage%', Icons.trending_up),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final categories = [
      {'id': 'all', 'label': 'All', 'icon': Icons.apps},
      {'id': 'study', 'label': 'Study', 'icon': Icons.school},
      {'id': 'social', 'label': 'Social', 'icon': Icons.people},
      {'id': 'battle', 'label': 'Battle', 'icon': Icons.sports_esports},
      {'id': 'marketplace', 'label': 'Shop', 'icon': Icons.shopping_bag},
      {'id': 'streak', 'label': 'Streak', 'icon': Icons.local_fire_department},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: categories.map((category) {
          final isSelected = _selectedCategory == category['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category['icon'] as IconData,
                    size: 16,
                    color: isSelected ? Colors.white : AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(category['label'] as String),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = category['id'] as String;
                });
              },
              selectedColor: AppTheme.primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppTheme.primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBadgeGrid(List<Achievement> achievements,
      {required bool isLocked}) {
    if (achievements.isEmpty) {
      return _buildEmptyState(isLocked);
    }

    return RefreshIndicator(
      onRefresh: _loadAchievements,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.75,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: achievements.length,
        itemBuilder: (context, index) {
          final achievement = achievements[index];
          return ProfileBadge(
            achievement: achievement,
            size: BadgeSize.medium,
            showLabel: true,
            isLocked: isLocked,
            onTap: () => _showBadgeDetail(achievement, isLocked),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isLocked) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isLocked ? Icons.lock_open : Icons.emoji_events,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            isLocked ? 'No locked badges' : 'No earned badges yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isLocked
                ? 'All badges are unlocked!'
                : 'Complete achievements to earn badges',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  List<Achievement> _filterAndSort(List<Achievement> achievements) {
    var filtered = achievements;

    // Filter by category
    if (_selectedCategory != 'all') {
      filtered = filtered.where((a) {
        return a.category.toLowerCase() == _selectedCategory.toLowerCase();
      }).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'recent':
        filtered.sort((a, b) {
          if (a.earnedAt == null && b.earnedAt == null) return 0;
          if (a.earnedAt == null) return 1;
          if (b.earnedAt == null) return -1;
          return b.earnedAt!.compareTo(a.earnedAt!);
        });
        break;
      case 'difficulty':
        filtered.sort((a, b) => b.difficulty.compareTo(a.difficulty));
        break;
      case 'progress':
        filtered.sort((a, b) {
          final progressA = (a.progress / a.targetValue).clamp(0.0, 1.0);
          final progressB = (b.progress / b.targetValue).clamp(0.0, 1.0);
          return progressB.compareTo(progressA);
        });
        break;
    }

    return filtered;
  }

  void _showBadgeDetail(Achievement achievement, bool isLocked) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BadgeDetailSheet(
        achievement: achievement,
        isLocked: isLocked,
      ),
    );
  }
}

/// Badge detail bottom sheet
class _BadgeDetailSheet extends StatelessWidget {
  final Achievement achievement;
  final bool isLocked;

  const _BadgeDetailSheet({
    required this.achievement,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Badge display
          ProfileBadge(
            achievement: achievement,
            size: BadgeSize.xlarge,
            showLabel: false,
            isLocked: isLocked,
          ),
          const SizedBox(height: 16),

          // Title and tier
          Text(
            achievement.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          BadgeTierIndicator(difficulty: achievement.difficulty),
          const SizedBox(height: 16),

          // Description
          Text(
            achievement.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),

          // Progress or earned date
          if (isLocked) ...[
            BadgeProgressIndicator(
              achievement: achievement,
              currentProgress: achievement.progress,
              targetProgress: achievement.targetValue,
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.successColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.successColor),
                  const SizedBox(width: 12),
                  Text(
                    'Earned ${_formatDate(achievement.earnedAt!)}',
                    style: const TextStyle(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Reward info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.stars, color: Colors.amber[700]),
                const SizedBox(width: 12),
                Text(
                  '${achievement.xpReward} XP Reward',
                  style: TextStyle(
                    color: Colors.amber[900],
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else {
      return '${(difference.inDays / 365).floor()} years ago';
    }
  }
}
