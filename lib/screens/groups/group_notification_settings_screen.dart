import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/group.dart';
import '../../models/group_notification_settings.dart';
import '../../services/group_notification_service.dart';
import '../../services/auth_service.dart';
import '../../services/error_handler.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';

/// 🚀 ENTERPRISE P0: Group Notification Settings Screen
/// Comprehensive UI for per-group notification preferences
///
/// Features:
/// - Mute duration options (1h, 8h, 1 week, always)
/// - Message notification toggles (preview, sender name)
/// - Smart filters (only mentions, only replies)
/// - Sound and vibration settings
/// - Priority control
class GroupNotificationSettingsScreen extends StatefulWidget {
  final Group group;

  const GroupNotificationSettingsScreen({
    super.key,
    required this.group,
  });

  @override
  State<GroupNotificationSettingsScreen> createState() =>
      _GroupNotificationSettingsScreenState();
}

class _GroupNotificationSettingsScreenState
    extends State<GroupNotificationSettingsScreen> {
  final GroupNotificationService _notificationService =
      GroupNotificationService();
  final AuthService _authService = AuthService();

  GroupNotificationSettings? _settings;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user != null) {
        _currentUserId = user.uid;
        final settings = await _notificationService.getSettings(
          userId: user.uid,
          groupId: widget.group.id,
        );

        setState(() {
          _settings = settings;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading notification settings: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<GradientThemeProvider>(context);

    if (_isLoading || _settings == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notification Settings'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: theme.currentGradient),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildGroupHeader(),
          const SizedBox(height: 24),
          _buildMuteSection(),
          const SizedBox(height: 24),
          _buildMessageNotificationsSection(),
          const SizedBox(height: 24),
          _buildSoundSection(),
          const SizedBox(height: 24),
          _buildPrioritySection(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildGroupHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(
              widget.group.icon,
              style: const TextStyle(fontSize: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.group.name,
                  style: ResponsiveTypography.title1(context),
                ),
                const SizedBox(height: 4),
                Text(
                  _settings!.isMuted
                      ? '🔕 ${_settings!.muteStatus}'
                      : '🔔 Notifications enabled',
                  style: ResponsiveTypography.body2(context).copyWith(
                    color: _settings!.isMuted ? Colors.orange : Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuteSection() {
    return _buildSection(
      icon: Icons.notifications_off,
      title: 'Mute Notifications',
      children: [
        _buildMuteDurationTile(MuteDuration.unmuted),
        const Divider(),
        _buildMuteDurationTile(MuteDuration.oneHour),
        const Divider(),
        _buildMuteDurationTile(MuteDuration.eightHours),
        const Divider(),
        _buildMuteDurationTile(MuteDuration.oneWeek),
        const Divider(),
        _buildMuteDurationTile(MuteDuration.always),
        if (_settings!.isMuted) ...[
          const Divider(),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You won\'t receive notifications until ${_formatMutedUntil(_settings!.mutedUntil)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMessageNotificationsSection() {
    return _buildSection(
      icon: Icons.message,
      title: 'Message Notifications',
      children: [
        _buildToggleTile(
          title: 'Show message preview',
          subtitle: 'Display message content in notifications',
          value: _settings!.showPreview,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(showPreview: value));
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Show sender name',
          subtitle: 'Display who sent the message',
          value: _settings!.showSenderName,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(showSenderName: value));
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Only notify for mentions',
          subtitle: 'Mute all messages except when you\'re @mentioned',
          value: _settings!.onlyMentions,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(onlyMentions: value));
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Only notify for replies',
          subtitle: 'Mute all messages except replies to your messages',
          value: _settings!.onlyReplies,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(onlyReplies: value));
          },
        ),
      ],
    );
  }

  Widget _buildSoundSection() {
    return _buildSection(
      icon: Icons.volume_up,
      title: 'Sound & Vibration',
      children: [
        ListTile(
          leading: const Icon(Icons.music_note),
          title: const Text('Notification sound'),
          subtitle: Text(_settings!.notificationSound),
          trailing: const Icon(Icons.chevron_right),
          onTap: _showSoundPicker,
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Vibrate',
          subtitle: 'Vibrate on new messages',
          value: _settings!.vibrate,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(vibrate: value));
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Show on lock screen',
          subtitle: 'Display notifications on lock screen',
          value: _settings!.showOnLockScreen,
          onChanged: (value) async {
            await _updateSettings(_settings!.copyWith(showOnLockScreen: value));
          },
        ),
      ],
    );
  }

  Widget _buildPrioritySection() {
    return _buildSection(
      icon: Icons.priority_high,
      title: 'Notification Priority',
      children: [
        _buildPriorityTile(NotificationPriority.low),
        const Divider(),
        _buildPriorityTile(NotificationPriority.normal),
        const Divider(),
        _buildPriorityTile(NotificationPriority.high),
      ],
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, size: 24),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: ResponsiveTypography.title1(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildMuteDurationTile(MuteDuration duration) {
    final isSelected = _settings!.muteDuration == duration;

    return ListTile(
      title: Text(
        duration.displayName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: duration == MuteDuration.unmuted
          ? const Text('Receive all notifications')
          : null,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
      ),
      selected: isSelected,
      onTap: () async {
        await _muteGroup(duration);
      },
    );
  }

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required bool value,
    required Future<void> Function(bool) onChanged,
  }) {
    return SwitchListTile(
      title: Text(
        title,
        style: ResponsiveTypography.title2(context),
      ),
      subtitle: Text(
        subtitle,
        style: ResponsiveTypography.body2(context)
            .copyWith(color: Colors.grey[600]),
      ),
      value: value,
      onChanged: _isSaving ? null : (newValue) => onChanged(newValue),
    );
  }

  Widget _buildPriorityTile(NotificationPriority priority) {
    final isSelected = _settings!.priority == priority;

    return ListTile(
      title: Text(
        priority.displayName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        priority.description,
        style: const TextStyle(fontSize: 12),
      ),
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
      ),
      selected: isSelected,
      onTap: () async {
        if (_currentUserId != null) {
          await _updatePriority(priority);
        }
      },
    );
  }

  Future<void> _muteGroup(MuteDuration duration) async {
    if (_currentUserId == null) return;

    setState(() => _isSaving = true);

    try {
      await _notificationService.muteGroup(
        userId: _currentUserId!,
        groupId: widget.group.id,
        duration: duration,
      );

      // Reload settings to get updated mute status
      await _loadSettings();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              duration == MuteDuration.unmuted
                  ? 'Notifications enabled'
                  : 'Muted for ${duration.displayName}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: () => _muteGroup(duration),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _updateSettings(GroupNotificationSettings newSettings) async {
    if (_currentUserId == null) return;

    setState(() => _isSaving = true);

    try {
      await _notificationService.updateSettings(
        userId: _currentUserId!,
        groupId: widget.group.id,
        settings: newSettings,
      );

      setState(() {
        _settings = newSettings;
      });
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: () => _updateSettings(newSettings),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _updatePriority(NotificationPriority priority) async {
    if (_currentUserId == null) return;

    setState(() => _isSaving = true);

    try {
      await _notificationService.updateNotificationPriority(
        userId: _currentUserId!,
        groupId: widget.group.id,
        priority: priority,
      );

      setState(() {
        _settings = _settings!.copyWith(priority: priority);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Priority set to ${priority.displayName}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: () => _updatePriority(priority),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showSoundPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notification Sound'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSoundOption('Default', 'default'),
            _buildSoundOption('Bell', 'bell'),
            _buildSoundOption('Chime', 'chime'),
            _buildSoundOption('Ping', 'ping'),
            _buildSoundOption('Ding', 'ding'),
            _buildSoundOption('Silent', 'silent'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundOption(String name, String value) {
    final isSelected = _settings!.notificationSound == value;

    return ListTile(
      title: Text(name),
      dense: true,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
      ),
      selected: isSelected,
      onTap: () async {
        if (_currentUserId != null) {
          await _notificationService.updateNotificationSound(
            userId: _currentUserId!,
            groupId: widget.group.id,
            sound: value,
          );

          setState(() {
            _settings = _settings!.copyWith(notificationSound: value);
          });

          if (mounted) {
            Navigator.pop(context);
          }
        }
      },
    );
  }

  String _formatMutedUntil(DateTime? mutedUntil) {
    if (mutedUntil == null) return '';

    final now = DateTime.now();
    final difference = mutedUntil.difference(now);

    if (difference.inDays > 36000) {
      return 'forever';
    } else if (difference.inDays > 0) {
      final date =
          '${mutedUntil.month}/${mutedUntil.day} at ${mutedUntil.hour}:${mutedUntil.minute.toString().padLeft(2, '0')}';
      return date;
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes.remainder(60)}m';
    } else {
      return '${difference.inMinutes}m';
    }
  }
}
