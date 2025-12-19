import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/battle_replay_service.dart';
import '../../models/battle_statistics.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/animations/animated_card.dart';
import '../battle_replay_screen.dart';

/// Screen to browse and filter past battle replays
class BattleReplaysListScreen extends StatefulWidget {
  const BattleReplaysListScreen({super.key});

  @override
  State<BattleReplaysListScreen> createState() =>
      _BattleReplaysListScreenState();
}

class _BattleReplaysListScreenState extends State<BattleReplaysListScreen>
    with SingleTickerProviderStateMixin {
  final BattleReplayService _replayService = BattleReplayService();

  late TabController _tabController;
  List<BattleReplayPreview> _replays = [];
  bool _isLoading = true;
  String? _error;

  // Filters
  BattleResult? _resultFilter;
  String? _subjectFilter;
  String _sortBy = 'recent'; // recent, score, duration

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadReplays();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadReplays() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final replays =
          await _replayService.getRecentReplayPreviews(userId, limit: 50);

      setState(() {
        _replays = replays;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<BattleReplayPreview> get _filteredReplays {
    var filtered = List<BattleReplayPreview>.from(_replays);

    // Apply result filter
    if (_resultFilter != null) {
      filtered = filtered.where((replay) {
        return replay.result == _resultFilter;
      }).toList();
    }

    // Apply subject filter
    if (_subjectFilter != null && _subjectFilter!.isNotEmpty) {
      filtered = filtered.where((replay) {
        return replay.subject.toLowerCase() == _subjectFilter!.toLowerCase();
      }).toList();
    }

    // Apply sorting
    switch (_sortBy) {
      case 'recent':
        filtered.sort((a, b) => b.completedAt.compareTo(a.completedAt));
        break;
      case 'score':
        filtered.sort((a, b) => b.myScore.compareTo(a.myScore));
        break;
      case 'duration':
        // Sort by question count as proxy for duration
        filtered.sort((a, b) => a.questionCount.compareTo(b.questionCount));
        break;
    }

    return filtered;
  }

  List<BattleReplayPreview> get _myReplays {
    return _filteredReplays;
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Battle Replays',
          style: ResponsiveTypography.title1(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
          tabs: const [
            Tab(
              icon: Icon(Icons.person),
              text: 'My Replays',
            ),
            Tab(
              icon: Icon(Icons.public),
              text: 'Public',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filters and Sort
          _buildFiltersBar(),

          // Tab View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMyReplaysTab(),
                _buildPublicReplaysTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Result Filter
            _buildFilterChip(
              label: 'All Results',
              selected: _resultFilter == null,
              onTap: () => setState(() => _resultFilter = null),
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Wins',
              selected: _resultFilter == BattleResult.win,
              onTap: () => setState(() => _resultFilter = BattleResult.win),
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Losses',
              selected: _resultFilter == BattleResult.loss,
              onTap: () => setState(() => _resultFilter = BattleResult.loss),
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Draws',
              selected: _resultFilter == BattleResult.draw,
              onTap: () => setState(() => _resultFilter = BattleResult.draw),
            ),
            const SizedBox(width: 16),

            // Sort Menu
            PopupMenuButton<String>(
              initialValue: _sortBy,
              onSelected: (value) => setState(() => _sortBy = value),
              child: Chip(
                avatar: const Icon(Icons.sort, size: 18),
                label: Text(_getSortLabel()),
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              ),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'recent',
                  child: Text('Most Recent'),
                ),
                const PopupMenuItem(
                  value: 'score',
                  child: Text('Highest Score'),
                ),
                const PopupMenuItem(
                  value: 'duration',
                  child: Text('Fastest'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text(label),
        backgroundColor: selected
            ? AppTheme.primaryColor
            : AppTheme.primaryColor.withValues(alpha: 0.2),
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.8),
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  String _getSortLabel() {
    switch (_sortBy) {
      case 'recent':
        return 'Recent';
      case 'score':
        return 'Score';
      case 'duration':
        return 'Fastest';
      default:
        return 'Sort';
    }
  }

  Widget _buildMyReplaysTab() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading replays',
              style: ResponsiveTypography.body1(context).copyWith(
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Colors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadReplays,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    final replays = _myReplays;

    if (replays.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_off_outlined,
              size: 64,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              _resultFilter != null
                  ? 'No replays match your filters'
                  : 'No battle replays yet',
              style: ResponsiveTypography.body1(context).copyWith(
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete battles to see replays here',
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            if (_resultFilter != null) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: () => setState(() {
                  _resultFilter = null;
                  _subjectFilter = null;
                }),
                icon: const Icon(Icons.clear_all),
                label: const Text('Clear Filters'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReplays,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: replays.length,
        itemBuilder: (context, index) {
          return _buildReplayCard(replays[index]);
        },
      ),
    );
  }

  Widget _buildPublicReplaysTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.public,
            size: 64,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Public Battles',
            style: ResponsiveTypography.title2(context).copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Watch battles from top players (feature under development)',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReplayCard(BattleReplayPreview replay) {
    final myScore = replay.myScore;
    final opponentScore = replay.opponentScore;
    final opponentName = replay.opponentName;
    final completedAt = replay.completedAt;
    final subject = replay.subject;
    final battleId = replay.battleId;
    final questionCount = replay.questionCount;

    final isWin = replay.result == BattleResult.win;
    final isLoss = replay.result == BattleResult.loss;

    final resultColor = isWin
        ? AppTheme.successColor
        : isLoss
            ? AppTheme.errorColor
            : Colors.orange;

    return AnimatedCard(
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BattleReplayScreen(battleId: battleId),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Result badge + opponent info
                Row(
                  children: [
                    // Result badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: resultColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: resultColor, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isWin
                                ? Icons.emoji_events
                                : isLoss
                                    ? Icons.close
                                    : Icons.handshake,
                            size: 16,
                            color: resultColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isWin
                                ? 'Victory'
                                : isLoss
                                    ? 'Defeat'
                                    : 'Draw',
                            style: TextStyle(
                              color: resultColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Time ago
                    Text(
                      _formatTimeAgo(completedAt),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Opponent row
                Row(
                  children: [
                    // Opponent avatar
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      child: Icon(
                        Icons.person,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Opponent name and subject
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opponentName,
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.school,
                                size: 14,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  subject,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '$questionCount Q',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Score and question count
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Score
                    Row(
                      children: [
                        Icon(
                          Icons.sports_score,
                          size: 20,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$myScore - $opponentScore',
                          style: ResponsiveTypography.title2(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    // Question count
                    Row(
                      children: [
                        Icon(
                          Icons.quiz,
                          size: 16,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$questionCount questions',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Watch replay button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BattleReplayScreen(battleId: battleId),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow, size: 20),
                    label: const Text('Watch Replay'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          AppTheme.primaryColor.withValues(alpha: 0.3),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final mins = difference.inMinutes;
      return '$mins ${mins == 1 ? "minute" : "minutes"} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? "hour" : "hours"} ago';
    } else if (difference.inDays < 7) {
      final days = difference.inDays;
      return '$days ${days == 1 ? "day" : "days"} ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? "week" : "weeks"} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? "month" : "months"} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? "year" : "years"} ago';
    }
  }
}
