import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/battle_matchmaking_service.dart';
import '../../services/social_features_integration_service.dart';
import '../../services/competitive_leaderboard_service.dart';
import '../../services/tournament_automation_service.dart';
import '../../theme/design_tokens.dart';
import '../../models/enhanced_battle.dart';

/// Advanced features widgets library
/// Provides UI components for matchmaking, social features, tournaments, and leaderboards

// ===========================
// Matchmaking Widgets
// ===========================

/// Matchmaking widget with queue status
class MatchmakingWidget extends StatefulWidget {
  final String userId;
  final String subject;
  final Function(String opponentId) onMatchFound;

  const MatchmakingWidget({
    super.key,
    required this.userId,
    required this.subject,
    required this.onMatchFound,
  });

  @override
  State<MatchmakingWidget> createState() => _MatchmakingWidgetState();
}

class _MatchmakingWidgetState extends State<MatchmakingWidget> {
  final BattleMatchmakingService _matchmakingService =
      BattleMatchmakingService();
  bool _searching = false;
  String? _status;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await _matchmakingService.getMatchmakingStats(widget.userId);
    if (mounted) {
      setState(() => _stats = stats);
    }
  }

  Future<void> _startMatchmaking() async {
    setState(() {
      _searching = true;
      _status = 'Searching for opponent...';
    });

    final result = await _matchmakingService.findMatch(
      userId: widget.userId,
      subject: widget.subject,
      difficulty: BattleDifficulty.medium,
    );

    if (result.success && result.opponentId != null) {
      setState(() => _status = 'Match found!');
      widget.onMatchFound(result.opponentId!);
    } else if (result.inQueue) {
      setState(() => _status = 'In queue... ${result.message}');
    } else {
      setState(() {
        _status = 'Error: ${result.message}';
        _searching = false;
      });
    }
  }

  Future<void> _cancelMatchmaking() async {
    await _matchmakingService.removeFromQueue(widget.userId);
    setState(() {
      _searching = false;
      _status = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Battle Matchmaking',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),

            // Stats
            if (_stats != null) ...[
              _buildStatRow('Skill Level',
                  '${_stats!['skillLevel']?.toStringAsFixed(0) ?? "N/A"}'),
              _buildStatRow('Win Rate',
                  '${((_stats!['winRate'] ?? 0.0) * 100).toStringAsFixed(1)}%'),
              _buildStatRow('Total Battles', '${_stats!['totalBattles'] ?? 0}'),
              const Divider(height: 24),
            ],

            // Status
            if (_status != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: DesignTokens.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    if (_searching)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_status!)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Action button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _searching ? _cancelMatchmaking : _startMatchmaking,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _searching ? Colors.red : DesignTokens.primary,
                ),
                child: Text(_searching ? 'Cancel' : 'Find Match'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// ===========================
// Social Features Widgets
// ===========================

/// Friends list widget
class FriendsListWidget extends StatefulWidget {
  final String userId;

  const FriendsListWidget({
    super.key,
    required this.userId,
  });

  @override
  State<FriendsListWidget> createState() => _FriendsListWidgetState();
}

class _FriendsListWidgetState extends State<FriendsListWidget> {
  final SocialFeaturesIntegrationService _socialService =
      SocialFeaturesIntegrationService();
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final friends = await _socialService.getFriends(widget.userId);
    final requests = await _socialService.getPendingRequests(widget.userId);
    if (mounted) {
      setState(() {
        _friends = friends;
        _requests = requests;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Friends',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),

            // Pending requests
            if (_requests.isNotEmpty) ...[
              Text(
                'Pending Requests (${_requests.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ..._requests.map((request) => _buildRequestTile(request)),
              const Divider(height: 24),
            ],

            // Friends list
            Text(
              'Friends (${_friends.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_friends.isEmpty)
              const Text('No friends yet')
            else
              ..._friends.map((friend) => _buildFriendTile(friend)),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestTile(Map<String, dynamic> request) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: request['photoURL'] != null
              ? CachedNetworkImageProvider(request['photoURL'])
              : null,
          child: request['photoURL'] == null
              ? Text(request['displayName'][0])
              : null,
        ),
        title: Text(request['displayName']),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check, color: Colors.green),
              onPressed: () async {
                await _socialService.acceptFriendRequest(
                  requestId: request['requestId'],
                  userId: widget.userId,
                );
                _loadData();
              },
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.red),
              onPressed: () async {
                await _socialService.rejectFriendRequest(
                  requestId: request['requestId'],
                  userId: widget.userId,
                );
                _loadData();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendTile(Map<String, dynamic> friend) {
    final isOnline = friend['isOnline'] ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundImage: friend['photoURL'] != null
                  ? CachedNetworkImageProvider(friend['photoURL'])
                  : null,
              child: friend['photoURL'] == null
                  ? Text(friend['displayName'][0])
                  : null,
            ),
            if (isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Text(friend['displayName']),
        subtitle: Text(isOnline ? 'Online' : 'Offline'),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => _showFriendOptions(friend),
        ),
      ),
    );
  }

  void _showFriendOptions(Map<String, dynamic> friend) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.videogame_asset),
            title: const Text('Challenge to Battle'),
            onTap: () {
              Navigator.pop(context);
              // Implement battle challenge
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_remove),
            title: const Text('Remove Friend'),
            onTap: () async {
              Navigator.pop(context);
              await _socialService.removeFriend(
                userId: widget.userId,
                friendId: friend['userId'],
              );
              _loadData();
            },
          ),
        ],
      ),
    );
  }
}

// ===========================
// Leaderboard Widgets
// ===========================

/// Global leaderboard widget
class LeaderboardWidget extends StatefulWidget {
  final String userId;
  final String period;

  const LeaderboardWidget({
    super.key,
    required this.userId,
    this.period = 'all_time',
  });

  @override
  State<LeaderboardWidget> createState() => _LeaderboardWidgetState();
}

class _LeaderboardWidgetState extends State<LeaderboardWidget> {
  final CompetitiveLeaderboardService _leaderboardService =
      CompetitiveLeaderboardService();
  List<Map<String, dynamic>> _leaderboard = [];
  Map<String, dynamic>? _userRank;
  bool _loading = true;
  String _selectedPeriod = 'all_time';

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.period;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final leaderboard = await _leaderboardService.getGlobalLeaderboard(
      period: _selectedPeriod,
      limit: 100,
    );
    final rank = await _leaderboardService.getUserRank(
      userId: widget.userId,
      period: _selectedPeriod,
    );
    if (mounted) {
      setState(() {
        _leaderboard = leaderboard;
        _userRank = rank;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Leaderboard',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                DropdownButton<String>(
                  value: _selectedPeriod,
                  items: const [
                    DropdownMenuItem(value: 'today', child: Text('Today')),
                    DropdownMenuItem(value: 'week', child: Text('This Week')),
                    DropdownMenuItem(value: 'month', child: Text('This Month')),
                    DropdownMenuItem(
                        value: 'all_time', child: Text('All Time')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedPeriod = value);
                      _loadData();
                    }
                  },
                ),
              ],
            ),
          ),

          // User's rank
          if (_userRank != null && _userRank!['rank'] > 0)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DesignTokens.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn('Rank', '#${_userRank!['rank']}'),
                  _buildStatColumn('XP', '${_userRank!['totalXP']}'),
                  _buildStatColumn('Win Rate',
                      '${((_userRank!['winRate'] ?? 0.0) * 100).toStringAsFixed(1)}%'),
                ],
              ),
            ),

          const Divider(height: 24),

          // Leaderboard list
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            )
          else if (_leaderboard.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text('No data available'),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: _leaderboard.length,
                itemBuilder: (context, index) {
                  final entry = _leaderboard[index];
                  return _buildLeaderboardTile(entry);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardTile(Map<String, dynamic> entry) {
    final rank = entry['rank'] as int;
    final isCurrentUser = entry['userId'] == widget.userId;

    Color? rankColor;
    if (rank == 1) {
      rankColor = Colors.amber;
    } else if (rank == 2) {
      rankColor = Colors.grey[400];
    } else if (rank == 3) {
      rankColor = Colors.brown[300];
    }

    return Container(
      color: isCurrentUser ? DesignTokens.primary.withValues(alpha: 0.1) : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: rankColor ?? Colors.grey[300],
          child: Text(
            '#$rank',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: rankColor != null ? Colors.white : Colors.black,
            ),
          ),
        ),
        title: Text(
          entry['displayName'],
          style: TextStyle(
            fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle:
            Text('${entry['wins']} wins • ${entry['totalBattles']} battles'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry['totalXP']} XP',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              '${((entry['winRate'] ?? 0.0) * 100).toStringAsFixed(0)}% WR',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================
// Tournament Schedule Widget
// ===========================

/// Tournament schedule widget
class TournamentScheduleWidget extends StatefulWidget {
  final String tournamentId;

  const TournamentScheduleWidget({
    super.key,
    required this.tournamentId,
  });

  @override
  State<TournamentScheduleWidget> createState() =>
      _TournamentScheduleWidgetState();
}

class _TournamentScheduleWidgetState extends State<TournamentScheduleWidget> {
  bool _loading = false;
  String? _status;

  Future<void> _generateBracket() async {
    setState(() => _loading = true);

    try {
      final tournamentService = TournamentAutomationService();

      // Fetch tournament details from Firestore
      final tournamentDoc = await FirebaseFirestore.instance
          .collection('tournaments')
          .doc(widget.tournamentId)
          .get();

      if (!tournamentDoc.exists) {
        throw Exception('Tournament not found');
      }

      final data = tournamentDoc.data()!;
      final typeStr = data['type'] as String;
      final participantIds = List<String>.from(data['participants'] ?? []);

      // Convert string to enum
      final type = TournamentType.values.firstWhere(
        (e) => e.toString().split('.').last == typeStr,
        orElse: () => TournamentType.singleElimination,
      );

      // Generate the bracket
      await tournamentService.generateBracket(
        tournamentId: widget.tournamentId,
        type: type,
        participantIds: participantIds,
      );

      setState(() {
        _loading = false;
        _status = 'Bracket generated successfully! ✅';
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_status!),
            backgroundColor: DesignTokens.success,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _status = 'Error generating bracket: $e';
      });

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_status!),
            backgroundColor: DesignTokens.error,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tournament Schedule',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (_status != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: DesignTokens.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_status!),
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _generateBracket,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Generate Bracket'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
