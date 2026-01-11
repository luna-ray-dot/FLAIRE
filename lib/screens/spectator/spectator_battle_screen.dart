// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../models/enhanced_battle.dart';
import '../../services/spectator_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../navigation/app_router.dart';

class SpectatorBattleScreen extends StatefulWidget {
  const SpectatorBattleScreen({
    super.key,
    required this.battle,
  });
  final EnhancedBattle battle;

  @override
  State<SpectatorBattleScreen> createState() => _SpectatorBattleScreenState();
}

class _SpectatorBattleScreenState extends State<SpectatorBattleScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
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
          appBar: AppBar(
            title: Text(
              'Spectating: ${widget.battle.name}',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: theme.colorScheme.onSurface,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
            actions: [
              IconButton(
                icon: Icon(Icons.info_outline,
                    color: theme.colorScheme.onSurface),
                onPressed: _showBattleInfo,
              ),
            ],
          ),
          body: StreamBuilder<BattleSpectatorData>(
            stream: context
                .read<EnhancedBattleProvider>()
                .watchBattleAsSpectator(widget.battle.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }

              if (!snapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary),
                  ),
                );
              }

              final data = snapshot.data!;
              final battle = data.battle;

              return Column(
                children: [
                  _buildBattleHeader(battle, data.spectatorCount),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: _buildMainContent(battle),
                        ),
                        Container(
                          width: 1,
                          color: theme.dividerColor,
                        ),
                        Expanded(
                          flex: 1,
                          child: _buildSidebar(data),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBattleHeader(EnhancedBattle battle, int spectatorCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: context.dividerColor.withValues(alpha: 0.3),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getStatusColor(battle.status),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _getStatusText(battle.status),
              style: TextStyle(
                color: context.onPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  battle.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${battle.questionCount} questions • ${_formatSecondsPerQuestion(battle)}s each • ${battle.subject}',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Icon(Icons.people, color: context.textSecondary, size: 16),
              const SizedBox(width: 4),
              Text(
                '${battle.participants.length} players',
                style: TextStyle(
                  fontSize: 14,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.visibility, color: context.textSecondary, size: 16),
              const SizedBox(width: 4),
              Text(
                '$spectatorCount watching',
                style: TextStyle(
                  fontSize: 14,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(EnhancedBattle battle) {
    if (battle.status == BattleStatus.waiting) {
      return _buildWaitingRoom(battle);
    } else if (battle.status == BattleStatus.active) {
      return _buildActiveBattle(battle);
    } else {
      return _buildCompletedBattle(battle);
    }
  }

  Widget _buildWaitingRoom(EnhancedBattle battle) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Waiting Room',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildParticipantsList(battle.participants),
          const SizedBox(height: 20),
          const Text(
            'Battle Settings',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildSettingsCard(battle),
        ],
      ),
    );
  }

  Widget _buildActiveBattle(EnhancedBattle battle) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildLiveLeaderboard(battle),
          const SizedBox(height: 20),
          _buildCurrentQuestion(battle),
          const SizedBox(height: 20),
          _buildActivityFeed(battle),
        ],
      ),
    );
  }

  Widget _buildCompletedBattle(EnhancedBattle battle) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'Battle Complete!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildFinalResults(battle),
        ],
      ),
    );
  }

  Widget _buildParticipantsList(List<BattleParticipant> participants) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Players',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...participants
                .map((participant) => _buildParticipantCard(participant)),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantCard(BattleParticipant participant) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRouter.userProfileRoute,
          arguments: {'userId': participant.userId},
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: context.dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.deepPurple,
              child: Text(
                participant.username.substring(0, 1).toUpperCase(),
                style: TextStyle(color: context.onPrimaryColor, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    participant.username,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Level ${participant.level}',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Ready',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.successColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard(EnhancedBattle battle) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSettingRow('Questions', '${battle.questionCount}'),
            _buildSettingRow(
                'Time per Question', '${battle.timePerQuestion} seconds'),
            _buildSettingRow(
                'Difficulty', battle.difficulty.name.toUpperCase()),
            _buildSettingRow('Subject', battle.subject),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveLeaderboard(EnhancedBattle battle) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Leaderboard',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...battle.participants
                .map((participant) => _buildLeaderboardRow(participant)),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardRow(BattleParticipant participant) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRouter.userProfileRoute,
          arguments: {'userId': participant.userId},
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: context.dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.deepPurple,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  '1', // This would be the actual rank
                  style: TextStyle(
                    color: context.onPrimaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              backgroundColor: Colors.deepPurple,
              radius: 16,
              child: Text(
                participant.username.substring(0, 1).toUpperCase(),
                style: TextStyle(color: context.onPrimaryColor, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                participant.username,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              '${participant.score} pts',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentQuestion(EnhancedBattle battle) {
    if (battle.questions.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text('No questions available'),
          ),
        ),
      );
    }

    final currentQuestion = battle.questions[battle.currentQuestionIndex];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${battle.currentQuestionIndex + 1} of ${battle.questionCount}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'LIVE',
                    style: TextStyle(
                      color: context.onPrimaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              currentQuestion.question,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            ...currentQuestion.options.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: context.dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.dividerColor,
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + index), // A, B, C, D
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        option,
                        style: const TextStyle(fontSize: 16),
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

  Widget _buildActivityFeed(EnhancedBattle battle) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Activity',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView(
                children: [
                  _buildActivityItem('Emma', true),
                  _buildActivityItem('Mike', true),
                  _buildActivityItem('Sarah', false),
                  _buildActivityItem('David', true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(String playerName, bool isCorrect) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isCorrect
            ? AppTheme.successColor.withValues(alpha: 0.1)
            : AppTheme.errorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCorrect ? Icons.check : Icons.close,
            color: isCorrect ? AppTheme.successColor : AppTheme.errorColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            playerName,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isCorrect ? AppTheme.successColor : AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinalResults(EnhancedBattle battle) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Final Results',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...battle.participants
                .map((participant) => _buildResultRow(participant)),
          ],
        ),
      ),
    );
  }

  Widget _buildResultRow(BattleParticipant participant) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRouter.userProfileRoute,
          arguments: {'userId': participant.userId},
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: context.dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.deepPurple,
              radius: 16,
              child: Text(
                participant.username.substring(0, 1).toUpperCase(),
                style: TextStyle(color: context.onPrimaryColor, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                participant.username,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              '${participant.score} pts',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(BattleSpectatorData data) {
    return Container(
      color: context.surfaceColor,
      child: Column(
        children: [
          Expanded(
            child: _buildSpectatorChat(data.battle.id),
          ),
          _buildChatInput(data.battle.id),
        ],
      ),
    );
  }

  Widget _buildSpectatorChat(String battleId) {
    return StreamBuilder<List<SpectatorMessage>>(
      stream:
          context.read<EnhancedBattleProvider>().watchSpectatorChat(battleId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data!;

        return ListView.builder(
          controller: _chatScrollController,
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return _buildChatMessage(message);
          },
        );
      },
    );
  }

  Widget _buildChatMessage(SpectatorMessage message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
              backgroundColor: Colors.deepPurple,
              radius: 12,
              child: Text(
                message.username.substring(0, 1).toUpperCase(),
                style: TextStyle(color: context.onPrimaryColor, fontSize: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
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
                  child: Text(
                    message.username,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  message.message,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatInput(String battleId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(
          top: BorderSide(color: context.dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onSubmitted: (message) => _sendMessage(battleId, message),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => _sendMessage(battleId, _messageController.text),
            icon: const Icon(Icons.send),
            color: Colors.deepPurple,
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(BattleStatus status) {
    switch (status) {
      case BattleStatus.waiting:
        return AppTheme.primaryColor;
      case BattleStatus.active:
        return AppTheme.successColor;
      case BattleStatus.completed:
        return Colors.grey;
      case BattleStatus.cancelled:
        return AppTheme.errorColor;
    }
  }

  String _getStatusText(BattleStatus status) {
    switch (status) {
      case BattleStatus.waiting:
        return 'WAITING';
      case BattleStatus.active:
        return 'ACTIVE';
      case BattleStatus.completed:
        return 'COMPLETED';
      case BattleStatus.cancelled:
        return 'CANCELLED';
    }
  }

  void _sendMessage(String battleId, String message) {
    if (message.trim().isEmpty) return;

    final provider = context.read<EnhancedBattleProvider>();
    provider
        .sendSpectatorMessage(
      battleId: battleId,
      message: message.trim(),
    )
        .then((error) {
      if (error == null) {
        _messageController.clear();
        _scrollToBottom();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showBattleInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.battle.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Subject: ${widget.battle.subject}'),
            Text('Questions: ${widget.battle.questionCount}'),
            Text(
                'Time per Question: ${_formatSecondsPerQuestion(widget.battle)}s'),
            Text('Difficulty: ${widget.battle.difficulty.name}'),
            Text(
                'Players: ${widget.battle.participants.length}/${widget.battle.maxPlayers}'),
            // Spectator count not available here; omit to avoid undefined reference
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatSecondsPerQuestion(EnhancedBattle battle) {
    // EnhancedBattle.timePerQuestion is an int (seconds)
    return battle.timePerQuestion.toString();
  }
}
