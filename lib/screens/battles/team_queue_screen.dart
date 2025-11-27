import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/battle_team.dart';
import '../../services/team_service.dart';
import '../../services/team_matchmaking_service.dart';
import '../../utils/logger.dart';
import '../battle/team_battle_screen.dart';
import '../../navigation/app_router.dart';

/// Screen displayed while team is waiting in matchmaking queue
class TeamQueueScreen extends StatefulWidget {
  final String teamId;
  final String subject;
  final String difficulty;

  const TeamQueueScreen({
    super.key,
    required this.teamId,
    required this.subject,
    required this.difficulty,
  });

  @override
  State<TeamQueueScreen> createState() => _TeamQueueScreenState();
}

class _TeamQueueScreenState extends State<TeamQueueScreen>
    with SingleTickerProviderStateMixin {
  final TeamService _teamService = TeamService();
  final TeamMatchmakingService _matchmakingService = TeamMatchmakingService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  BattleTeam? _team;
  TeamQueue? _queue;
  int _queuePosition = 0;
  int _elapsedSeconds = 0;
  Timer? _positionTimer;
  Timer? _elapsedTimer;
  bool _isLeavingQueue = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadTeam();
    _startTimers();
  }

  void _setupAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _startTimers() {
    // Update queue position every 5 seconds
    _positionTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _updateQueuePosition();
    });

    // Update elapsed time every second
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });
  }

  Future<void> _loadTeam() async {
    try {
      final team = await _teamService.getTeam(widget.teamId);
      if (team != null && mounted) {
        setState(() {
          _team = team;
        });
        _updateQueuePosition();
      }
    } catch (e) {
      Logger.error('Error loading team: $e');
    }
  }

  Future<void> _updateQueuePosition() async {
    if (_team == null) return;

    try {
      final position = await _matchmakingService.getQueuePosition(
        teamId: widget.teamId,
        subject: widget.subject,
        difficulty: widget.difficulty,
        teamSize: _team!.teamSize,
      );

      if (mounted && position >= 0) {
        setState(() {
          _queuePosition = position;
        });
      }
    } catch (e) {
      Logger.error('Error updating queue position: $e');
    }
  }

  Future<void> _leaveQueue() async {
    if (_isLeavingQueue) return;

    setState(() {
      _isLeavingQueue = true;
    });

    try {
      await _matchmakingService.leaveQueue(teamId: widget.teamId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      Logger.error('Error leaving queue: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error leaving queue: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLeavingQueue = false;
        });
      }
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _positionTimer?.cancel();
    _elapsedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _leaveQueue();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E21),
        appBar: AppBar(
          title: const Text('Finding Match'),
          backgroundColor: const Color(0xFF1D1E33),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _isLeavingQueue ? null : _leaveQueue,
          ),
        ),
        body: StreamBuilder<BattleTeam?>(
          stream: _teamService.watchTeam(widget.teamId),
          builder: (context, teamSnapshot) {
            if (teamSnapshot.hasData) {
              _team = teamSnapshot.data;

              // Check if match was found (team status changed to inBattle)
              if (_team?.status == TeamStatus.inBattle) {
                // Match found! Navigate to battle
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _showMatchFoundDialog();
                  }
                });
              }
            }

            return StreamBuilder<TeamQueue?>(
              stream: _matchmakingService.watchQueue(widget.teamId),
              builder: (context, queueSnapshot) {
                _queue = queueSnapshot.data;

                return SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              children: [
                                const SizedBox(height: 20),
                                _buildSearchingAnimation(),
                                const SizedBox(height: 40),
                                _buildQueueInfo(),
                                const SizedBox(height: 30),
                                _buildTeamInfo(),
                                const SizedBox(height: 30),
                                _buildMatchCriteria(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _buildLeaveQueueButton(),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchingAnimation() {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: Container(
        width: 180,
        height: 180,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [
              Color(0xFF4A148C),
              Color(0xFF7B1FA2),
              Color(0xFF9C27B0),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9C27B0).withValues(alpha: 0.5),
              blurRadius: 30,
              spreadRadius: 10,
            ),
          ],
        ),
        child: const Icon(
          Icons.search,
          size: 80,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildQueueInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Searching for Opponents...',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildQueueStat(
                icon: Icons.queue,
                label: 'Position',
                value: _queuePosition > 0 ? '#$_queuePosition' : '-',
              ),
              _buildQueueStat(
                icon: Icons.timer,
                label: 'Elapsed',
                value: _formatTime(_elapsedSeconds),
              ),
              _buildQueueStat(
                icon: Icons.schedule,
                label: 'Estimated',
                value: _queue?.estimatedWaitTime != null
                    ? _formatTime(_queue!.estimatedWaitTime!)
                    : '-',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQueueStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF9C27B0), size: 28),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamInfo() {
    if (_team == null) {
      return const CircularProgressIndicator();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _team!.teamIcon ?? '⚔️',
                style: const TextStyle(fontSize: 32),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _team!.teamName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_team!.members.length}v${_team!.members.length} ${_team!.type.name.toUpperCase()}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24),
          const SizedBox(height: 16),
          const Text(
            'Team Members',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ..._team!.members.map((member) => _buildMemberRow(member)),
        ],
      ),
    );
  }

  Widget _buildMemberRow(TeamMember member) {
    final isCaptain = member.role == TeamRole.captain;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRouter.userProfileRoute,
                arguments: {'userId': member.userId},
              );
            },
            child: CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFF9C27B0),
              backgroundImage: member.avatarUrl != null
                  ? NetworkImage(member.avatarUrl!)
                  : null,
              child: member.avatarUrl == null
                  ? Text(
                      member.username[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRouter.userProfileRoute,
                  arguments: {'userId': member.userId},
                );
              },
              child: Text(
                member.username,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          if (isCaptain)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFD700)),
              ),
              child: const Text(
                'CAPTAIN',
                style: TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMatchCriteria() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Match Criteria',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildCriteriaRow(Icons.book, 'Subject', widget.subject),
          const SizedBox(height: 12),
          _buildCriteriaRow(Icons.speed, 'Difficulty', widget.difficulty),
          const SizedBox(height: 12),
          _buildCriteriaRow(
            Icons.group,
            'Team Size',
            '${_team?.teamSize ?? 2}v${_team?.teamSize ?? 2}',
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF9C27B0), size: 24),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLeaveQueueButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isLeavingQueue ? null : _leaveQueue,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            disabledBackgroundColor: Colors.red.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isLeavingQueue
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Leave Queue',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  void _showMatchFoundDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1E33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.withValues(alpha: 0.2),
              ),
              child: const Icon(
                Icons.check_circle,
                size: 60,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Match Found!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Preparing battle...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              color: Colors.green,
            ),
          ],
        ),
      ),
    );

    // Navigate to Team Battle screen with battle ID
    _navigateToTeamBattle();
  }

  /// Navigate to team battle screen
  /// Fetches the battle ID from Firestore and navigates to the battle
  Future<void> _navigateToTeamBattle() async {
    try {
      // Wait a moment for battle creation to complete
      await Future.delayed(const Duration(seconds: 1));

      // Query for the battle that contains this team
      final battleQuery = await _matchmakingService.getBattleForTeam(
        teamId: widget.teamId,
      );

      if (battleQuery != null && mounted) {
        // Close the dialog and queue screen, then navigate to battle
        Navigator.of(context).pop(); // Close dialog
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => TeamBattleScreen(
              battleId: battleQuery,
            ),
          ),
        );
      } else {
        // Battle not found yet, retry after a short delay
        if (mounted) {
          await Future.delayed(const Duration(seconds: 1));
          await _navigateToTeamBattle(); // Retry
        }
      }
    } catch (e) {
      Logger.error('Error navigating to team battle: $e');
      if (mounted) {
        Navigator.of(context).pop(); // Close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting battle: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.of(context).pop(); // Go back to previous screen
      }
    }
  }
}
