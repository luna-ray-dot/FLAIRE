import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'dart:async';
import 'package:file_picker/file_picker.dart';
import '../../models/enhanced_battle.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/battle_service.dart' as battle_svc;
import '../../providers/auth_provider.dart';
import 'enhanced_battle_flashcard_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/battles/content_approval_widget.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';

class WaitingRoomScreen extends StatefulWidget {
  const WaitingRoomScreen({
    super.key,
    required this.battleId,
  });
  final String battleId;

  @override
  State<WaitingRoomScreen> createState() => _WaitingRoomScreenState();
}

class _WaitingRoomScreenState extends State<WaitingRoomScreen> {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final battle_svc.BattleService _contentService = battle_svc.BattleService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _isUploadingContent = false;
  Timer? _readyCheckTimer;
  int _readyCheckSecondsRemaining = 30;
  bool _readyCheckActive = false;

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
    _readyCheckTimer?.cancel();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Waiting Room',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showBattleInfo(context),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: StreamBuilder<EnhancedBattle>(
          stream: _battleService.watchBattle(widget.battleId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData) {
              return const Center(
                child: Text('Battle not found'),
              );
            }

            final battle = snapshot.data!;

            return Column(
              children: [
                // Battle Info Section
                _buildBattleInfoSection(battle),

                // Content Approval Section (Fix 2.3)
                if (battle.contentStatus != BattleContentStatus.noContent ||
                    battle.creatorId == currentUser?.id)
                  ContentApprovalWidget(
                    battleId: widget.battleId,
                    battle: battle,
                  ),

                // Upload Content Button (for creator only, when no content)
                if (battle.contentStatus == BattleContentStatus.noContent &&
                    battle.creatorId == currentUser?.id)
                  _buildUploadContentButton(),

                // Player List Section
                Expanded(
                  flex: 2,
                  child: _buildPlayerListSection(battle, currentUser?.id),
                ),

                // Chat Section
                Expanded(
                  flex: 3,
                  child: _buildChatSection(battle),
                ),

                // Action Buttons
                _buildActionButtons(battle, currentUser?.id),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBattleInfoSection(EnhancedBattle battle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey.shade400, Colors.grey.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Battle Name
          Text(
            battle.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 8),

          // Battle Settings
          Row(
            children: [
              _buildInfoChip('${battle.questionCount} questions'),
              const SizedBox(width: 8),
              _buildInfoChip('${battle.timePerQuestion}s per question'),
              const SizedBox(width: 8),
              _buildInfoChip(battle.difficulty.name.toUpperCase()),
            ],
          ),

          const SizedBox(height: 12),

          // Battle Code (if private)
          if (battle.access == BattleAccess.private &&
              battle.battleCode != null)
            _buildBattleCodeSection(battle.battleCode!),

          // Player Count
          Text(
            '${battle.participants.length}/${battle.maxPlayers == 999 ? '∞' : battle.maxPlayers} players',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),

          // 🆕 Content Preview for opponents
          if (battle.allowContentPreview && battle.contentPreview != null)
            _buildContentPreviewSection(battle),
        ],
      ),
    );
  }

  /// 🆕 Build content preview section for opponents to see what they'll be tested on
  Widget _buildContentPreviewSection(EnhancedBattle battle) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(Icons.visibility, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Content Preview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (battle.contentWordCount != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${battle.contentWordCount} words',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Summary
          Text(
            battle.contentPreview!,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.4,
            ),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),

          // Key Topics
          if (battle.contentTopics != null &&
              battle.contentTopics!.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              '📚 Key Topics:',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: battle.contentTopics!
                  .take(6)
                  .map((topic) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.purple.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.purple.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          topic,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],

          const SizedBox(height: 8),

          // Hint text
          Text(
            '💡 Use this preview to prepare for the battle!',
            style: TextStyle(
              color: Colors.amber.shade300,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildBattleCodeSection(String battleCode) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Battle Code',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                battleCode,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy, color: Colors.white),
                onPressed: () => _copyBattleCode(battleCode),
                tooltip: 'Copy code',
              ),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: () => _shareBattleCode(battleCode),
                tooltip: 'Share code',
              ),
              IconButton(
                icon: const Icon(Icons.qr_code, color: Colors.white),
                onPressed: () => _showQRCode(battleCode),
                tooltip: 'Show QR code',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerListSection(EnhancedBattle battle, String? currentUserId) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Players',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: battle.maxPlayers,
              itemBuilder: (context, index) {
                if (index < battle.participants.length) {
                  final participant = battle.participants[index];
                  return _buildPlayerCard(
                      participant, battle.creatorId == participant.userId);
                } else {
                  return _buildEmptySlotCard();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCard(BattleParticipant participant, bool isCreator) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isCurrentUser = participant.userId == authProvider.user?.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCreator ? Colors.amber : Colors.grey.shade300,
          width: isCreator ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar - Tappable for profile navigation
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.userProfileRoute,
                    arguments: {'userId': participant.userId},
                  );
                },
                child: CircleAvatar(
                  radius: 24,
                  backgroundImage: participant.avatarUrl != null
                      ? CachedNetworkImageProvider(participant.avatarUrl!)
                      : null,
                  child: participant.avatarUrl == null
                      ? Text(
                          participant.username.isNotEmpty
                              ? participant.username[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        )
                      : null,
                ),
              ),

              const SizedBox(width: 12),

              // Player Info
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
                              arguments: {'userId': participant.userId},
                            );
                          },
                          child: Text(
                            participant.username,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (isCreator) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Level ${participant.level}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Ready Status Indicator
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 300),
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: participant.isReady ? value : 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: participant.isReady
                              ? [Colors.green.shade400, Colors.green.shade600]
                              : [
                                  Colors.orange.shade400,
                                  Colors.orange.shade600
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: (participant.isReady
                                    ? Colors.green
                                    : Colors.orange)
                                .withValues(alpha: 0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            participant.isReady
                                ? Icons.check_circle
                                : Icons.schedule,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            participant.isReady ? 'Ready' : 'Not Ready',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // Ready Button (only for current user)
          if (isCurrentUser) ...[
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _toggleReady(participant.isReady),
                      icon: Icon(
                        participant.isReady ? Icons.cancel : Icons.check_circle,
                        size: 20,
                      ),
                      label: Text(
                        participant.isReady ? 'Not Ready' : 'I\'m Ready!',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: participant.isReady
                            ? Colors.orange.shade500
                            : Colors.green.shade500,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: participant.isReady ? 2 : 6,
                        shadowColor:
                            (participant.isReady ? Colors.orange : Colors.green)
                                .withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],

          // Ready Check Timeout (only show when active)
          if (isCurrentUser && _readyCheckActive && !participant.isReady) ...[
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, 10 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.red.shade300,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.warning_amber,
                            color: Colors.red.shade600,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Ready up in $_readyCheckSecondsRemaining seconds or be kicked!',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptySlotCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.grey.shade300,
          style: BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey.shade200,
            child: Icon(
              Icons.person_add,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Waiting for players...',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatSection(EnhancedBattle battle) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chat',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<BattleMessage>>(
              stream: _battleService.watchBattleChat(widget.battleId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'No messages yet. Start the conversation!',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _chatScrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildChatMessage(message);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _buildChatInput(battle),
        ],
      ),
    );
  }

  Widget _buildChatMessage(BattleMessage message) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isCurrentUser = message.userId == authProvider.user?.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isCurrentUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey.shade100,
              child: Text(
                message.username.isNotEmpty
                    ? message.username[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isCurrentUser ? Colors.deepPurple : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isCurrentUser)
                    Text(
                      message.username,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  Text(
                    message.message,
                    style: TextStyle(
                      color: isCurrentUser ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.timeDisplay,
                    style: TextStyle(
                      fontSize: 10,
                      color:
                          isCurrentUser ? Colors.white70 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isCurrentUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey.shade100,
              child: Text(
                message.username.isNotEmpty
                    ? message.username[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChatInput(EnhancedBattle battle) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _messageController,
            decoration: InputDecoration(
              hintText: 'Type a message...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
            ),
            maxLines: null,
            onSubmitted: (text) => _sendMessage(text),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () => _sendMessage(_messageController.text),
          icon: const Icon(Icons.send),
          style: IconButton.styleFrom(
            backgroundColor: Colors.deepPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildUploadContentButton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ElevatedButton.icon(
        onPressed: _isUploadingContent ? null : _uploadContent,
        icon: _isUploadingContent
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.upload_file),
        label: Text(
          _isUploadingContent ? 'Uploading...' : 'Upload Study Material',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(EnhancedBattle battle, String? currentUserId) {
    final isCreator = battle.creatorId == currentUserId;
    final allPlayersReady = battle.participants.length >= 2 &&
        battle.participants.every((p) => p.isReady);
    final canStart = isCreator &&
        allPlayersReady &&
        battle.contentStatus == BattleContentStatus.ready;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          // All Players Ready Indicator
          if (battle.participants.length >= 2 &&
              battle.contentStatus == BattleContentStatus.ready)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: allPlayersReady ? value : 0.0,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade400, Colors.green.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.3),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'All Players Ready!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isCreator) ...[
                          const SizedBox(width: 8),
                          const Text(
                            '🚀',
                            style: TextStyle(fontSize: 20),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),

          // Not All Ready Warning
          if (battle.participants.length >= 2 &&
              !allPlayersReady &&
              battle.contentStatus == BattleContentStatus.ready &&
              isCreator &&
              !_readyCheckActive)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.orange.shade300,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: Colors.orange.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Waiting for all players to ready up...',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _startReadyCheck,
                    icon: const Icon(Icons.timer, size: 16),
                    label: const Text(
                      'Force Ready Check',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.orange.shade800,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                    ),
                  ),
                ],
              ),
            ),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _leaveBattle(),
                  child: const Text('Leave Battle'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: canStart ? () => _startBattle() : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    _getStartButtonText(
                        battle, isCreator, canStart, allPlayersReady),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getStartButtonText(EnhancedBattle battle, bool isCreator,
      bool canStart, bool allPlayersReady) {
    if (!isCreator) {
      return 'Waiting for host to start...';
    }

    if (battle.participants.length < 2) {
      return 'Need ${2 - battle.participants.length} more players';
    }

    if (!allPlayersReady) {
      return 'Waiting for all players to ready up';
    }

    switch (battle.contentStatus) {
      case BattleContentStatus.noContent:
        return 'Upload content first';
      case BattleContentStatus.uploading:
        return 'Uploading content...';
      case BattleContentStatus.uploaded:
      case BattleContentStatus.pending:
        final approvedCount =
            battle.contentApprovals.values.where((v) => v).length;
        return 'Waiting for approvals ($approvedCount/${battle.participants.length})';
      case BattleContentStatus.approved:
        return 'Approved, generating...';
      case BattleContentStatus.generating:
        return 'Generating questions...';
      case BattleContentStatus.ready:
        return canStart ? 'Start Battle' : 'Battle Ready!';
      case BattleContentStatus.failed:
        return 'Generation failed';
    }
  }

  // Action methods
  void _toggleReady(bool currentReadyStatus) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) return;

      // Toggle ready status
      await _battleService.toggleReadyStatus(
          widget.battleId, !currentReadyStatus);

      // Show feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  !currentReadyStatus ? Icons.check_circle : Icons.cancel,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  !currentReadyStatus
                      ? 'You\'re ready! Waiting for others...'
                      : 'Ready status removed',
                ),
              ],
            ),
            backgroundColor: !currentReadyStatus ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating ready status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startReadyCheck() {
    setState(() {
      _readyCheckActive = true;
      _readyCheckSecondsRemaining = 30;
    });

    // Start countdown timer
    _readyCheckTimer =
        Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _readyCheckSecondsRemaining--;
      });

      // Time's up - kick unready players
      if (_readyCheckSecondsRemaining <= 0) {
        timer.cancel();
        await _kickUnreadyPlayers();
        if (mounted) {
          setState(() {
            _readyCheckActive = false;
          });
        }
      }
    });

    // Show dialog to inform users
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.timer, color: Colors.orange.shade600),
            const SizedBox(width: 8),
            const Text('Ready Check Started!'),
          ],
        ),
        content: const Text(
          'All players must ready up within 30 seconds or they will be removed from the battle.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  Future<void> _kickUnreadyPlayers() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUserId = authProvider.user?.id;

      // Get current battle state
      final battleDoc = await FirebaseFirestore.instance
          .collection('battles')
          .doc(widget.battleId)
          .get();

      if (!battleDoc.exists || battleDoc.data() == null) return;

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);

      // Find unready players (excluding creator)
      final unreadyPlayers = battle.participants
          .where((p) => !p.isReady && p.userId != battle.creatorId)
          .toList();

      // Kick unready players
      for (final player in unreadyPlayers) {
        await _battleService.leaveBattle(widget.battleId);

        // If current user was kicked, show message and exit
        if (player.userId == currentUserId && mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You were removed from the battle for not readying up in time.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
          return;
        }
      }

      // Show success message if players were kicked
      if (mounted && unreadyPlayers.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${unreadyPlayers.length} player(s) removed for not readying up.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error during ready check: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Action methods

  void _copyBattleCode(String code) async {
    // Implement clipboard copy
    await Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Battle code copied to clipboard!')),
    );
  }

  void _shareBattleCode(String code) {
    Share.share(
      'Join my battle! Use code: $code\n\nDownload FLAIRE to join: [app link]',
      subject: 'Join my FLAIRE battle!',
    );
  }

  void _showQRCode(String code) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Battle Code QR'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
              data: code,
              version: QrVersions.auto,
              size: 200.0,
            ),
            const SizedBox(height: 16),
            Text(
              'Scan this QR code to join the battle',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;

    _battleService.sendChatMessage(
      battleId: widget.battleId,
      message: text.trim(),
    );

    _messageController.clear();
    _scrollToBottom();
  }

  void _startBattle() async {
    final result = await _battleService.startBattle(widget.battleId);
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result)),
      );
    } else {
      // Navigate to battle screen with beautiful flashcards
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              EnhancedBattleFlashcardScreen(battleId: widget.battleId),
        ),
      );
    }
  }

  void _leaveBattle() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Battle'),
        content: const Text('Are you sure you want to leave this battle?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadContent() async {
    setState(() => _isUploadingContent = true);

    try {
      // Show options dialog: File or Text
      final option = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Upload Study Material'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.file_upload),
                title: const Text('Upload File'),
                subtitle: const Text('PDF, image, or text file'),
                onTap: () => Navigator.pop(context, 'file'),
              ),
              ListTile(
                leading: const Icon(Icons.text_fields),
                title: const Text('Enter Text'),
                subtitle: const Text('Type or paste content'),
                onTap: () => Navigator.pop(context, 'text'),
              ),
            ],
          ),
        ),
      );

      if (option == null) {
        setState(() => _isUploadingContent = false);
        return;
      }

      Map<String, dynamic>? uploadResult;

      if (option == 'file') {
        // Pick file
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'txt', 'jpg', 'jpeg', 'png'],
        );

        if (result != null && result.files.single.path != null) {
          final file = File(result.files.single.path!);

          if (!mounted) return;

          // Show uploading status
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white)),
                  ),
                  SizedBox(width: 16),
                  Text('Uploading file...'),
                ],
              ),
              duration: Duration(seconds: 10),
            ),
          );

          // Upload file
          uploadResult = await _contentService.uploadBattleContent(
            userId: Provider.of<AuthProvider>(context, listen: false).user!.id,
            file: file,
          );

          // Update battle document
          await FirebaseFirestore.instance
              .collection('battles')
              .doc(widget.battleId)
              .update({
            'uploadedContentUrl': uploadResult['url'],
            'uploadedContentText': uploadResult['text'],
            'uploadedContentType': uploadResult['type'],
            'uploadedContentFileName': result.files.single.name,
            'contentStatus': BattleContentStatus.uploaded.name,
            'contentUploadedAt': FieldValue.serverTimestamp(),
          });
        }
      } else if (option == 'text') {
        // Show text input dialog
        String? textContent;
        await showDialog(
          context: context,
          builder: (context) {
            final textController = TextEditingController();
            return AlertDialog(
              title: const Text('Enter Study Material'),
              content: TextField(
                controller: textController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText: 'Paste or type your study material here...',
                  border: OutlineInputBorder(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    textContent = textController.text;
                    Navigator.pop(context);
                  },
                  child: const Text('Upload'),
                ),
              ],
            );
          },
        );

        if (textContent != null && textContent!.trim().isNotEmpty) {
          // Upload text
          uploadResult = await _contentService.uploadBattleContent(
            userId: Provider.of<AuthProvider>(context, listen: false).user!.id,
            text: textContent,
          );

          // Update battle document
          await FirebaseFirestore.instance
              .collection('battles')
              .doc(widget.battleId)
              .update({
            'uploadedContentText': uploadResult['text'],
            'uploadedContentType': 'text',
            'uploadedContentFileName': 'Text Content',
            'contentStatus': BattleContentStatus.uploaded.name,
            'contentUploadedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      if (mounted && uploadResult != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Content uploaded! Waiting for team approval.'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Error uploading content: $e')),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingContent = false);
      }
    }
  }

  void _showBattleInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Battle Information'),
        content: const Text('Battle details and settings will be shown here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
