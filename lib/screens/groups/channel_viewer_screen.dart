import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import '../../models/groups/group_channel.dart';
import '../../models/groups/group_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups/advanced_group_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/sounds/sound_manager.dart';
import '../../widgets/groups/message_bubble.dart';
import '../../widgets/groups/message_input.dart';

class ChannelViewerScreen extends StatefulWidget {
  final String groupId;
  final GroupChannel channel;

  const ChannelViewerScreen({
    super.key,
    required this.groupId,
    required this.channel,
  });

  @override
  State<ChannelViewerScreen> createState() => _ChannelViewerScreenState();
}

class _ChannelViewerScreenState extends State<ChannelViewerScreen> {
  final ScrollController _scrollController = ScrollController();
  GroupMessage? _replyingTo;
  GroupMessage? _editing;

  @override
  void initState() {
    super.initState();
    // Load the group (messages will be streamed via messagesStream)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdvancedGroupProvider>().loadGroup(widget.groupId);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _deleteMessage(GroupMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title:
            const Text('Delete Message', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to delete this message?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final groupProvider = context.read<AdvancedGroupProvider>();
      final authProvider = context.read<AuthProvider>();
      final soundManager = context.read<SoundManager>();

      await groupProvider.deleteMessage(
        groupId: widget.groupId,
        messageId: message.id,
        userId: authProvider.user?.id ?? '',
      );

      await soundManager.playSound(SoundEvent.messageDeleted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final groupProvider = context.watch<AdvancedGroupProvider>();
    final currentUserId = authProvider.user?.id ?? '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.6),
                    Colors.black.withValues(alpha: 0.4),
                  ],
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.channel.isPrivate)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.lock,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                Expanded(
                  child: Text(
                    widget.channel.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (widget.channel.description.isNotEmpty)
              Text(
                widget.channel.description,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            onPressed: () => _showChannelInfo(),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.currentGradient.colors.first.withValues(alpha: 0.3),
              theme.currentGradient.colors.last.withValues(alpha: 0.1),
              Colors.black,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Column(
          children: [
            // Messages list
            Expanded(
              child: StreamBuilder<List<GroupMessage>>(
                stream: groupProvider.messagesStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading messages: ${snapshot.error}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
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
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Be the first to send a message!',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Scroll to bottom when new messages arrive
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _scrollToBottom();
                  });

                  return RefreshIndicator(
                    onRefresh: () async {
                      await groupProvider.loadGroup(widget.groupId);
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final sender =
                            groupProvider.currentGroup?.members.firstWhere(
                          (m) => m.userId == message.senderId,
                          orElse: () =>
                              groupProvider.currentGroup!.members.first,
                        );

                        return MessageBubble(
                          message: message,
                          sender: sender,
                          isCurrentUser: message.senderId == currentUserId,
                          onReply: () {
                            setState(() {
                              _replyingTo = message;
                              _editing = null;
                            });
                          },
                          onEdit: message.senderId == currentUserId
                              ? () {
                                  setState(() {
                                    _editing = message;
                                    _replyingTo = null;
                                  });
                                }
                              : null,
                          onDelete: message.senderId == currentUserId
                              ? () => _deleteMessage(message)
                              : null,
                          onForward: () => _showForwardDialog(message),
                        );
                      },
                    ),
                  );
                },
              ),
            ),

            // Message input
            MessageInput(
              groupId: widget.groupId,
              channelId: widget.channel.id,
              replyingTo: _replyingTo,
              editing: _editing,
              onCancelReply: () {
                setState(() {
                  _replyingTo = null;
                });
              },
              onCancelEdit: () {
                setState(() {
                  _editing = null;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChannelInfo() {
    final theme = context.read<GradientThemeProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black.withValues(alpha: 0.9),
                  Colors.black.withValues(alpha: 0.7),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.currentGradient.colors.first
                                .withValues(alpha: 0.3),
                            theme.currentGradient.colors.last
                                .withValues(alpha: 0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getChannelIcon(),
                        color: _getChannelColor(),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.channel.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _getChannelTypeName(),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(color: Colors.white24),
                const SizedBox(height: 16),
                _buildInfoRow(
                    'Description',
                    widget.channel.description.isEmpty
                        ? 'No description'
                        : widget.channel.description),
                const SizedBox(height: 12),
                _buildInfoRow(
                    'Privacy', widget.channel.isPrivate ? 'Private' : 'Public'),
                const SizedBox(height: 12),
                _buildInfoRow(
                    'Slow Mode',
                    widget.channel.slowMode
                        ? 'Enabled (${widget.channel.slowModeCooldown?.inSeconds ?? 0}s)'
                        : 'Disabled'),
                const SizedBox(height: 12),
                _buildInfoRow('Created By', widget.channel.createdBy),
                const SizedBox(height: 12),
                _buildInfoRow('Created At',
                    '${widget.channel.createdAt.day}/${widget.channel.createdAt.month}/${widget.channel.createdAt.year}'),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.currentGradient.colors.first,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  IconData _getChannelIcon() {
    switch (widget.channel.type) {
      case ChannelType.text:
        return Icons.tag;
      case ChannelType.announcement:
        return Icons.campaign;
      case ChannelType.studySession:
        return Icons.school;
      case ChannelType.resources:
        return Icons.folder;
      case ChannelType.questions:
        return Icons.help_outline;
      case ChannelType.polls:
        return Icons.poll;
      case ChannelType.media:
        return Icons.photo_library;
    }
  }

  Color _getChannelColor() {
    switch (widget.channel.type) {
      case ChannelType.text:
        return Colors.blue;
      case ChannelType.announcement:
        return Colors.orange;
      case ChannelType.studySession:
        return Colors.green;
      case ChannelType.resources:
        return Colors.purple;
      case ChannelType.questions:
        return Colors.cyan;
      case ChannelType.polls:
        return Colors.pink;
      case ChannelType.media:
        return Colors.amber;
    }
  }

  String _getChannelTypeName() {
    switch (widget.channel.type) {
      case ChannelType.text:
        return 'Text Channel';
      case ChannelType.announcement:
        return 'Announcement Channel';
      case ChannelType.studySession:
        return 'Study Session';
      case ChannelType.resources:
        return 'Resources';
      case ChannelType.questions:
        return 'Q&A Channel';
      case ChannelType.polls:
        return 'Polls';
      case ChannelType.media:
        return 'Media Gallery';
    }
  }

  /// Show forward message dialog
  Future<void> _showForwardDialog(GroupMessage message) async {
    final groupProvider = context.read<AdvancedGroupProvider>();
    final authProvider = context.read<AuthProvider>();

    // Get all user groups
    final userGroups = groupProvider.userGroups;

    if (userGroups.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No groups available to forward to'),
          ),
        );
      }
      return;
    }

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _ForwardMessageDialog(
        message: message,
        groups: userGroups,
        currentGroupId: widget.groupId,
      ),
    );

    if (result != null && mounted) {
      final targetGroupId = result['groupId']!;
      final targetChannelId = result['channelId']!;

      try {
        // Forward the message
        await groupProvider.sendMessage(
          groupId: targetGroupId,
          channelId: targetChannelId,
          senderId: authProvider.user?.id ?? '',
          senderName: authProvider.user?.displayName ?? 'Anonymous',
          content:
              '📤 Forwarded from ${message.senderName}:\n\n${message.content}',
          type: message.type,
          media: message.media,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Message forwarded successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to forward message: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}

/// Dialog for selecting where to forward a message
class _ForwardMessageDialog extends StatefulWidget {
  final GroupMessage message;
  final List<dynamic> groups;
  final String currentGroupId;

  const _ForwardMessageDialog({
    required this.message,
    required this.groups,
    required this.currentGroupId,
  });

  @override
  State<_ForwardMessageDialog> createState() => _ForwardMessageDialogState();
}

class _ForwardMessageDialogState extends State<_ForwardMessageDialog> {
  String? _selectedGroupId;
  String? _selectedChannelId;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();

    // Get selected group
    final selectedGroup = _selectedGroupId != null
        ? widget.groups.firstWhere((g) => g.id == _selectedGroupId)
        : null;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.currentGradient.colors.first.withValues(alpha: 0.95),
              theme.currentGradient.colors.last.withValues(alpha: 0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(Icons.forward, color: Colors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Forward Message',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white24, height: 1),

            // Message preview
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.message,
                    color: Colors.white70,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.message.content.length > 50
                          ? '${widget.message.content.substring(0, 50)}...'
                          : widget.message.content,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Group selection
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const Text(
                    'Select Group:',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...widget.groups.map((group) {
                    final isSelected = _selectedGroupId == group.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.2)
                            : Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.5)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedGroupId = group.id;
                            _selectedChannelId =
                                null; // Reset channel selection
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: isSelected
                                    ? Center(
                                        child: Container(
                                          width: 12,
                                          height: 12,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${group.channels.length} channels',
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.7),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (selectedGroup != null) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Select Channel:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...selectedGroup.channels.map((channel) {
                      final isSelected = _selectedChannelId == channel.id;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.2)
                              : Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.5)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedChannelId = channel.id;
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? Center(
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        channel.name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        channel.description,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),

            const Divider(color: Colors.white24, height: 1),

            // Action buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed:
                        _selectedGroupId != null && _selectedChannelId != null
                            ? () {
                                Navigator.pop(context, {
                                  'groupId': _selectedGroupId!,
                                  'channelId': _selectedChannelId!,
                                });
                              }
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: theme.currentGradient.colors.first,
                      disabledBackgroundColor: Colors.white24,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Forward'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
