import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/battle_team.dart';
import '../../services/team_service.dart';
import '../../services/team_chat_service.dart';
import '../../services/team_matchmaking_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import '../battles/team_queue_screen.dart';

/// Team Lobby Screen
///
/// Comprehensive team lobby with enterprise features:
/// - Real-time member list with roles and status
/// - Integrated chat with quick messages
/// - Invite system with shareable team code
/// - Ready check system
/// - Captain controls (kick, promote, settings)
/// - Start matchmaking (Captain only)
/// - Leave/Disband team options
class TeamLobbyScreen extends StatefulWidget {
  final String teamId;

  const TeamLobbyScreen({
    super.key,
    required this.teamId,
  });

  @override
  State<TeamLobbyScreen> createState() => _TeamLobbyScreenState();
}

class _TeamLobbyScreenState extends State<TeamLobbyScreen>
    with SingleTickerProviderStateMixin {
  final TeamService _teamService = TeamService();
  final TeamChatService _chatService = TeamChatService();
  final TeamMatchmakingService _matchmakingService = TeamMatchmakingService();

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  late TabController _tabController;
  bool _isReady = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _toggleReady(String userId, BattleTeam team) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final newReadyStatus = !_isReady;

      // Call TeamService to update ready status
      await _teamService.setReady(
        teamId: widget.teamId,
        userId: userId,
        isReady: newReadyStatus,
      );

      // Update local state
      setState(() => _isReady = newReadyStatus);

      _showSuccess(
        newReadyStatus ? 'Marked as ready! ✅' : 'Marked as not ready ⏳',
      );

      Logger.info(
        'User $userId toggled ready to $newReadyStatus in team ${widget.teamId}',
      );
    } catch (e) {
      Logger.error('Failed to toggle ready: $e');
      _showError('Failed to update ready status. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _startMatchmaking(BattleTeam team) async {
    // Check if all members are ready
    final allReady = team.members.every((member) => member.isReady);
    if (!allReady) {
      _showError('All members must be ready before starting matchmaking');
      return;
    }

    // Check if team is full
    if (!team.isFull) {
      _showError(
        'Team must be full (${team.members.length}/${team.teamSize}) before starting',
      );
      return;
    }

    // Show battle preferences dialog
    final preferences = await _showBattlePreferencesDialog();
    if (preferences == null) {
      // User cancelled
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Join matchmaking queue
      await _matchmakingService.joinQueue(
        teamId: widget.teamId,
        subject: preferences['subject']!,
        difficulty: preferences['difficulty']!,
        teamSize: team.teamSize,
      );

      if (mounted) {
        // Update team status to inQueue
        await _teamService.updateTeamStatus(
          widget.teamId,
          TeamStatus.inQueue,
        );

        // Navigate to team queue screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TeamQueueScreen(
              teamId: widget.teamId,
              subject: preferences['subject']!,
              difficulty: preferences['difficulty']!,
            ),
          ),
        );

        Logger.info(
          'Team ${widget.teamId} started matchmaking: ${preferences['subject']} ${preferences['difficulty']}',
        );
      }
    } catch (e) {
      Logger.error('Failed to start matchmaking: $e');
      if (mounted) {
        _showError('Failed to start matchmaking. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Show dialog to select battle preferences
  Future<Map<String, String>?> _showBattlePreferencesDialog() async {
    String selectedSubject = 'Mathematics';
    String selectedDifficulty = 'medium';

    final subjects = [
      'Mathematics',
      'Science',
      'History',
      'Geography',
      'Literature',
      'General Knowledge',
    ];

    final difficulties = [
      'easy',
      'medium',
      'hard',
      'expert',
    ];

    return await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(
                Icons.settings,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 12),
              const Text('Battle Preferences'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose your battle settings:',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),

                // Subject selection
                const Text(
                  'Subject',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedSubject,
                      items: subjects.map((subject) {
                        return DropdownMenuItem(
                          value: subject,
                          child: Text(subject),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedSubject = value);
                        }
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Difficulty selection
                const Text(
                  'Difficulty',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: difficulties.map((difficulty) {
                    final isSelected = difficulty == selectedDifficulty;
                    Color difficultyColor;
                    IconData difficultyIcon;

                    switch (difficulty) {
                      case 'easy':
                        difficultyColor = Colors.green;
                        difficultyIcon = Icons.sentiment_satisfied;
                        break;
                      case 'medium':
                        difficultyColor = Colors.orange;
                        difficultyIcon = Icons.sentiment_neutral;
                        break;
                      case 'hard':
                        difficultyColor = Colors.red;
                        difficultyIcon = Icons.sentiment_dissatisfied;
                        break;
                      case 'expert':
                        difficultyColor = Colors.purple;
                        difficultyIcon = Icons.star;
                        break;
                      default:
                        difficultyColor = Colors.grey;
                        difficultyIcon = Icons.help;
                    }

                    return InkWell(
                      onTap: () {
                        setState(() => selectedDifficulty = difficulty);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? difficultyColor.withValues(alpha: 0.2)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? difficultyColor
                                : Colors.grey[300]!,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              difficultyIcon,
                              size: 20,
                              color: isSelected
                                  ? difficultyColor
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              difficulty.toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? difficultyColor
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Info banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: Colors.blue[700],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You\'ll be matched with teams of similar skill level',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context, {
                  'subject': selectedSubject,
                  'difficulty': selectedDifficulty,
                });
              },
              icon: const Icon(Icons.rocket_launch),
              label: const Text('Start Matchmaking'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _leaveTeam(String userId, bool isCaptain) async {
    final confirmed = await _showConfirmDialog(
      title: isCaptain ? 'Disband Team?' : 'Leave Team?',
      message: isCaptain
          ? 'This will disband the team for all members. Are you sure?'
          : 'Are you sure you want to leave this team? You can join again if invited.',
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      if (isCaptain) {
        // Captain disbands the entire team
        await _teamService.disbandTeam(widget.teamId, userId);
        Logger.info('Captain $userId disbanded team ${widget.teamId}');
      } else {
        // Regular member leaves the team
        await _teamService.leaveTeam(
          teamId: widget.teamId,
          userId: userId,
        );
        Logger.info('User $userId left team ${widget.teamId}');
      }

      if (mounted) {
        // Show success message
        _showSuccess(
          isCaptain ? 'Team disbanded successfully' : 'You left the team',
        );

        // Navigate back after a short delay
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      Logger.error('Failed to ${isCaptain ? "disband" : "leave"} team: $e');
      if (mounted) {
        _showError(
          'Failed to ${isCaptain ? "disband" : "leave"} team. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUser = authProvider.user;

    if (currentUser == null) return;

    try {
      await _chatService.sendMessage(
        teamId: widget.teamId,
        userId: currentUser.id,
        username: currentUser.displayName,
        message: message.trim(),
      );

      _messageController.clear();

      // Scroll to bottom
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      Logger.error('Failed to send message: $e');
      _showError('Failed to send message');
    }
  }

  Future<void> _sendQuickMessage(String message) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUser = authProvider.user;

    if (currentUser == null) return;

    try {
      await _chatService.sendQuickMessage(
        teamId: widget.teamId,
        userId: currentUser.id,
        username: currentUser.displayName,
        quickMessage: message,
      );
    } catch (e) {
      Logger.error('Failed to send quick message: $e');
    }
  }

  void _copyTeamCode() {
    Clipboard.setData(ClipboardData(text: widget.teamId));
    _showSuccess('Team code copied to clipboard!');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    return Scaffold(
      body: StreamBuilder<BattleTeam?>(
        stream: _teamService.watchTeam(widget.teamId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Team not found'));
          }

          final team = snapshot.data!;
          final isCaptain = currentUser?.id == team.captainId;

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).primaryColor,
                  Theme.of(context).colorScheme.secondary,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // App bar
                  _buildAppBar(team, isCaptain, currentUser?.id ?? ''),

                  // Team info card
                  _buildTeamInfoCard(team),

                  // Tabs
                  _buildTabBar(),

                  // Tab content
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildMembersTab(
                            team, isCaptain, currentUser?.id ?? ''),
                        _buildChatTab(),
                      ],
                    ),
                  ),

                  // Bottom action bar
                  _buildActionBar(team, isCaptain, currentUser?.id ?? ''),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppBar(BattleTeam team, bool isCaptain, String currentUserId) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _leaveTeam(currentUserId, isCaptain),
            icon: Icon(
              isCaptain ? Icons.delete : Icons.exit_to_app,
              color: Colors.white,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.red.withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.teamName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (team.isPermanent) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Permanent Team',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: _copyTeamCode,
            icon: const Icon(Icons.share, color: Colors.white),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamInfoCard(BattleTeam team) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Team status
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.people,
                  label: 'Members',
                  value: '${team.members.length}/${team.teamSize}',
                  color: Colors.blue,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey[300],
              ),
              // Team status
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.shield,
                  label: 'Status',
                  value: team.status.name.toUpperCase(),
                  color: Colors.green,
                ),
              ),
            ],
          ),
          if (team.teamDescription != null &&
              team.teamDescription!.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              team.teamDescription!,
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: Colors.grey[900],
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Theme.of(context).primaryColor,
        unselectedLabelColor: Colors.white,
        tabs: const [
          Tab(
            icon: Icon(Icons.people),
            text: 'Members',
          ),
          Tab(
            icon: Icon(Icons.chat),
            text: 'Chat',
          ),
        ],
      ),
    );
  }

  Widget _buildMembersTab(
      BattleTeam team, bool isCaptain, String currentUserId) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: team.members.length,
        separatorBuilder: (context, index) => const Divider(height: 24),
        itemBuilder: (context, index) {
          final member = team.members[index];
          final isCurrentUser = member.userId == currentUserId;
          final isMemberCaptain = member.role == TeamRole.captain;

          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? Colors.blue.withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isCurrentUser
                  ? Border.all(color: Colors.blue, width: 2)
                  : null,
            ),
            child: Row(
              children: [
                // Avatar - Tappable for profile navigation
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRouter.userProfileRoute,
                      arguments: {'userId': member.userId},
                    );
                  },
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor:
                        isMemberCaptain ? Colors.amber : Colors.blue[300],
                    child: Icon(
                      isMemberCaptain ? Icons.star : Icons.person,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Member info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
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
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isCurrentUser) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'YOU',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            isMemberCaptain ? Icons.shield : Icons.person,
                            size: 14,
                            color: isMemberCaptain ? Colors.amber : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isMemberCaptain ? 'Captain' : 'Member',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Ready status
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: member.isReady
                        ? Colors.green.withValues(alpha: 0.2)
                        : Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: member.isReady ? Colors.green : Colors.orange,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        member.isReady ? Icons.check_circle : Icons.pending,
                        size: 16,
                        color: member.isReady ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        member.isReady ? 'Ready' : 'Not Ready',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: member.isReady ? Colors.green : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatTab() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Messages
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _chatService.watchMessages(teamId: widget.teamId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to say hi!',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildChatMessage(message);
                  },
                );
              },
            ),
          ),

          // Quick messages
          _buildQuickMessages(),

          // Message input
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildChatMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRouter.userProfileRoute,
                arguments: {'userId': message.userId},
              );
            },
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blue[300],
              child: Text(
                message.username[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRouter.userProfileRoute,
                          arguments: {'userId': message.userId},
                        );
                      },
                      child: Text(
                        message.username,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatTimestamp(message.timestamp ?? DateTime.now()),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: message.type == MessageType.quick
                        ? Colors.blue.withValues(alpha: 0.1)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message.message,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMessages() {
    final quickMessages = [
      '👍 Nice!',
      '⚡ Go go go!',
      '🎯 Focus!',
      '✅ Ready!',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(
          top: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: quickMessages.map((msg) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => _sendQuickMessage(msg),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue),
                  ),
                  child: Text(
                    msg,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onSubmitted: _sendMessage,
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: () => _sendMessage(_messageController.text),
            icon: const Icon(Icons.send),
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(
      BattleTeam team, bool isCaptain, String currentUserId) {
    final allReady = team.members.every((m) => m.isReady);
    final teamFull = team.members.length == team.teamSize;

    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          // Ready button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _toggleReady(currentUserId, team),
              icon: Icon(_isReady ? Icons.check_circle : Icons.pending),
              label: Text(_isReady ? 'Ready' : 'Not Ready'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isReady ? Colors.green : Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          if (isCaptain) ...[
            const SizedBox(width: 12),
            // Start button (Captain only)
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: (!teamFull || !allReady || _isLoading)
                    ? null
                    : () => _startMatchmaking(team),
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.rocket_launch),
                label: const Text('Start Matchmaking'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
