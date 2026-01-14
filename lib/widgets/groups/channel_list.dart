import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import '../../models/groups/group_channel.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/sounds/sound_manager.dart';

class ChannelList extends StatelessWidget {
  final String groupId;
  final List<GroupChannel> channels;
  final String? selectedChannelId;
  final Function(GroupChannel) onChannelSelected;
  final Function(GroupChannel)? onChannelEdit;
  final Function(GroupChannel)? onChannelDelete;

  const ChannelList({
    super.key,
    required this.groupId,
    required this.channels,
    this.selectedChannelId,
    required this.onChannelSelected,
    this.onChannelEdit,
    this.onChannelDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        final isSelected = channel.id == selectedChannelId;

        return Dismissible(
          key: Key(channel.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (direction) async {
            return await _showChannelOptions(context, channel);
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.red.withValues(alpha: 0.5),
                ],
              ),
            ),
            child: const Icon(
              Icons.more_horiz,
              color: Colors.white,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: _buildChannelTile(context, channel, isSelected, theme),
          ),
        );
      },
    );
  }

  Widget _buildChannelTile(
    BuildContext context,
    GroupChannel channel,
    bool isSelected,
    GradientThemeProvider theme,
  ) {
    final soundManager = context.read<SoundManager>();

    return GestureDetector(
      onTap: () {
        soundManager.playSound(SoundEvent.buttonPress);
        onChannelSelected(channel);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isSelected
                    ? [
                        theme.currentGradient.colors.first.withValues(alpha: 0.4),
                        theme.currentGradient.colors.last.withValues(alpha: 0.3),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.1),
                        Colors.white.withValues(alpha: 0.05),
                      ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.4)
                    : Colors.white.withValues(alpha: 0.15),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                // Channel icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getChannelColor(channel.type).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getChannelIcon(channel.type),
                    color: _getChannelColor(channel.type),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Channel name and info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Private indicator
                          if (channel.isPrivate)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.lock,
                                size: 14,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          // Channel name
                          Expanded(
                            child: Text(
                              channel.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (channel.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            channel.description,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      // Last message time
                      if (channel.lastMessageTime != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            _formatTime(channel.lastMessageTime!),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Unread count badge
                if (channel.unreadCount > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.currentGradient.colors.first,
                          theme.currentGradient.colors.last,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      channel.unreadCount > 99
                          ? '99+'
                          : channel.unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                // Slow mode indicator
                if (channel.slowMode)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.speed,
                      size: 16,
                      color: Colors.orange.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getChannelIcon(ChannelType type) {
    switch (type) {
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

  Color _getChannelColor(ChannelType type) {
    switch (type) {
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

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.day}/${time.month}';
    }
  }

  Future<bool?> _showChannelOptions(
      BuildContext context, GroupChannel channel) async {
    final theme = context.read<GradientThemeProvider>();

    return await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black.withValues(alpha: 0.8),
                  Colors.black.withValues(alpha: 0.6),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Channel info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.currentGradient.colors.first.withValues(alpha: 0.3),
                            theme.currentGradient.colors.last.withValues(alpha: 0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getChannelIcon(channel.type),
                        color: _getChannelColor(channel.type),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            channel.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (channel.description.isNotEmpty)
                            Text(
                              channel.description,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: Colors.white24),
                const SizedBox(height: 12),

                // Options
                _buildOption(
                  context,
                  icon: Icons.notifications_off,
                  title: 'Mute Channel',
                  onTap: () {
                    Navigator.pop(context, false);
                    _muteChannel(context, channel);
                  },
                ),
                const SizedBox(height: 12),
                _buildOption(
                  context,
                  icon: Icons.info_outline,
                  title: 'Channel Info',
                  onTap: () {
                    Navigator.pop(context, false);
                    _showChannelInfo(context, channel);
                  },
                ),
                if (onChannelEdit != null) ...[
                  const SizedBox(height: 12),
                  _buildOption(
                    context,
                    icon: Icons.edit,
                    title: 'Edit Channel',
                    onTap: () {
                      Navigator.pop(context, false);
                      onChannelEdit!(channel);
                    },
                  ),
                ],
                if (onChannelDelete != null) ...[
                  const SizedBox(height: 12),
                  _buildOption(
                    context,
                    icon: Icons.delete,
                    title: 'Delete Channel',
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context, true);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: color ?? Colors.white,
              size: 24,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                color: color ?? Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _muteChannel(BuildContext context, GroupChannel channel) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${channel.name} muted'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black87,
      ),
    );
  }

  void _showChannelInfo(BuildContext context, GroupChannel channel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title: Text(
          channel.name,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Type', _getChannelTypeName(channel.type)),
            const SizedBox(height: 8),
            _buildInfoRow('Description', channel.description),
            const SizedBox(height: 8),
            _buildInfoRow('Privacy', channel.isPrivate ? 'Private' : 'Public'),
            const SizedBox(height: 8),
            _buildInfoRow(
                'Slow Mode', channel.slowMode ? 'Enabled' : 'Disabled'),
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  String _getChannelTypeName(ChannelType type) {
    switch (type) {
      case ChannelType.text:
        return 'Text';
      case ChannelType.announcement:
        return 'Announcement';
      case ChannelType.studySession:
        return 'Study Session';
      case ChannelType.resources:
        return 'Resources';
      case ChannelType.questions:
        return 'Questions';
      case ChannelType.polls:
        return 'Polls';
      case ChannelType.media:
        return 'Media';
    }
  }
}
