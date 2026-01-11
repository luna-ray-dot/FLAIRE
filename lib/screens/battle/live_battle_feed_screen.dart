import 'package:flutter/material.dart';
import '../../services/live_battle_feed_service.dart';
import '../../services/spectator_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../battle/spectator_view_screen.dart';

/// Live Battle Feed Screen
/// Shows all active battles with filtering and discovery features
class LiveBattleFeedScreen extends StatefulWidget {
  const LiveBattleFeedScreen({super.key});

  @override
  State<LiveBattleFeedScreen> createState() => _LiveBattleFeedScreenState();
}

class _LiveBattleFeedScreenState extends State<LiveBattleFeedScreen>
    with SingleTickerProviderStateMixin {
  final LiveBattleFeedService _feedService = LiveBattleFeedService();
  final SpectatorService _spectatorService = SpectatorService();

  late TabController _tabController;
  BattleFeedFilter _currentFilter = BattleFeedFilter.all;
  String? _selectedSubject;
  String? _selectedDifficulty;

  final List<String> _subjects = [
    'Math',
    'Science',
    'History',
    'English',
    'Programming'
  ];
  final List<String> _difficulties = ['Easy', 'Medium', 'Hard', 'Expert'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _currentFilter = BattleFeedFilter.values[_tabController.index];
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.12),
                theme.colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: _buildAppBar(),
          body: Column(
            children: [
              _buildTabBar(),
              _buildFilters(),
              _buildStats(),
              Expanded(child: _buildBattleList()),
            ],
          ),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          AppTheme.gradientText(
            'LIVE BATTLES',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: _showSearchDialog,
          tooltip: 'Search battles',
        ),
        IconButton(
          icon: const Icon(Icons.filter_list),
          onPressed: _showFilterDialog,
          tooltip: 'Advanced filters',
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        tabs: const [
          Tab(text: 'ALL'),
          Tab(text: 'FRIENDS'),
          Tab(text: 'FEATURED'),
          Tab(text: 'TRENDING'),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    if (_selectedSubject == null && _selectedDifficulty == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_selectedSubject != null)
            _buildFilterChip(
              'Subject: $_selectedSubject',
              () => setState(() => _selectedSubject = null),
            ),
          if (_selectedDifficulty != null)
            _buildFilterChip(
              'Difficulty: $_selectedDifficulty',
              () => setState(() => _selectedDifficulty = null),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onRemove) {
    return Chip(
      label: Text(label),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onRemove,
      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
      labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
      deleteIconColor: Colors.white,
    );
  }

  Widget _buildStats() {
    return FutureBuilder<BattleFeedStats>(
      future: _feedService.getBattleFeedStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final stats = snapshot.data!;
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.withValues(alpha: 0.2),
                Colors.blue.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                  Icons.flash_on, stats.activeBattles.toString(), 'Active'),
              _buildStatItem(Icons.visibility, stats.totalSpectators.toString(),
                  'Watching'),
              _buildStatItem(
                  Icons.star, stats.featuredBattles.toString(), 'Featured'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildBattleList() {
    return StreamBuilder<List<BattleFeedItem>>(
      stream: _getBattleStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        final battles = snapshot.data ?? [];

        if (battles.isEmpty) {
          return _buildEmptyState();
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {}); // Trigger rebuild to refresh stream
          },
          color: AppTheme.primaryColor,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: battles.length,
            itemBuilder: (context, index) {
              return _buildBattleCard(battles[index]);
            },
          ),
        );
      },
    );
  }

  Stream<List<BattleFeedItem>> _getBattleStream() {
    switch (_currentFilter) {
      case BattleFeedFilter.friendsOnly:
        return _feedService.getFriendBattles();
      case BattleFeedFilter.featured:
        return _feedService.getFeaturedBattles();
      case BattleFeedFilter.trending:
        return _feedService.getTrendingBattles();
      case BattleFeedFilter.all:
        return _feedService.getActiveBattles(
          subject: _selectedSubject,
          difficulty: _selectedDifficulty,
        );
    }
  }

  Widget _buildBattleCard(BattleFeedItem item) {
    final battle = item.battle;
    final participant1 =
        battle.participants.isNotEmpty ? battle.participants[0] : null;
    final participant2 =
        battle.participants.length > 1 ? battle.participants[1] : null;

    return GestureDetector(
      onTap: () => _joinBattle(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isFeatured
                ? AppTheme.accentColor
                : Colors.white.withValues(alpha: 0.1),
            width: item.isFeatured ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with badges
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (item.isFeatured)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text(
                            'FEATURED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(Icons.visibility,
                          color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${item.spectatorCount}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Participants
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (participant1 != null)
                    _buildParticipantAvatar(participant1),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.subject} • ${item.difficulty}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (participant2 != null)
                    _buildParticipantAvatar(participant2),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.progressText,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${(item.progress * 100).toInt()}%',
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.progress,
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.primaryColor),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Watch button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _joinBattle(item),
                  icon: const Icon(Icons.play_arrow, size: 20),
                  label: const Text('WATCH BATTLE'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantAvatar(dynamic participant) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppTheme.primaryGradient,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: Text(
              participant.username[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${participant.score ?? 0}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
          const SizedBox(height: 24),
          Text(
            'Loading active battles...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_esports_outlined,
              size: 80,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              _getEmptyStateTitle(),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _getEmptyStateMessage(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'Something went wrong',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getEmptyStateTitle() {
    switch (_currentFilter) {
      case BattleFeedFilter.friendsOnly:
        return 'No Friend Battles';
      case BattleFeedFilter.featured:
        return 'No Featured Battles';
      case BattleFeedFilter.trending:
        return 'No Trending Battles';
      default:
        return 'No Active Battles';
    }
  }

  String _getEmptyStateMessage() {
    switch (_currentFilter) {
      case BattleFeedFilter.friendsOnly:
        return 'Your friends aren\'t battling right now.\nInvite them to start an epic battle!';
      case BattleFeedFilter.featured:
        return 'No featured battles at the moment.\nCheck back soon for exciting matches!';
      case BattleFeedFilter.trending:
        return 'No trending battles right now.\nBe the first to start one!';
      default:
        return 'No battles are currently active.\nStart one to get things going!';
    }
  }

  Future<void> _joinBattle(BattleFeedItem item) async {
    try {
      // Join as spectator
      final error = await _spectatorService.joinAsSpectator(item.battleId);

      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Navigate to spectator view
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SpectatorViewScreen(battleId: item.battleId),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error joining battle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join battle: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Battles'),
        content: TextField(
          decoration: const InputDecoration(
            hintText: 'Enter participant name...',
            prefixIcon: Icon(Icons.search),
          ),
          onSubmitted: (value) async {
            Navigator.pop(context);
            await _feedService.searchBattlesByParticipant(value);
            // Results are automatically filtered in the stream
            setState(() {
              _currentFilter = BattleFeedFilter.all;
            });
          },
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filters'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<String>(
              value: _selectedSubject,
              hint: const Text('Select Subject'),
              items: _subjects
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (value) {
                setState(() => _selectedSubject = value);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
            DropdownButton<String>(
              value: _selectedDifficulty,
              hint: const Text('Select Difficulty'),
              items: _difficulties
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (value) {
                setState(() => _selectedDifficulty = value);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
