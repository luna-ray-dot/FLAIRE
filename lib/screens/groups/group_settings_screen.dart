import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/group.dart';
import '../../services/advanced_group_service.dart';
import '../../services/auth_service.dart';
import '../../services/error_handler.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';

/// 🚀 ENTERPRISE P0: Group Settings Screen
/// Comprehensive UI for editing all 20+ GroupSettings fields
///
/// Features:
/// - Permission controls (who can message, share, invite, etc.)
/// - Moderation settings (admin approval, mute new members, etc.)
/// - Auto-delete messages configuration
/// - Message limits (length, voice duration, file size, pinned count)
/// - Feature toggles (reactions, voice, files, mentions)
/// - Admin-only access control
class GroupSettingsScreen extends StatefulWidget {
  final Group group;

  const GroupSettingsScreen({
    super.key,
    required this.group,
  });

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  final AdvancedGroupService _groupService = AdvancedGroupService();
  final AuthService _authService = AuthService();

  late GroupSettings _settings;
  bool _isLoading = false;
  bool _hasChanges = false;
  String? _currentUserId;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _settings = _cloneSettings(widget.group.settings);
    _initializeUser();
  }

  GroupSettings _cloneSettings(GroupSettings original) {
    return GroupSettings(
      whoCanMessage: original.whoCanMessage,
      whoCanShare: original.whoCanShare,
      whoCanInvite: original.whoCanInvite,
      whoCanUploadMaterials: original.whoCanUploadMaterials,
      whoCanCreateBattles: original.whoCanCreateBattles,
      whoCanScheduleSessions: original.whoCanScheduleSessions,
      materialApprovalRequired: original.materialApprovalRequired,
      whoCanChangeGroupInfo: original.whoCanChangeGroupInfo,
      whoCanPinMessages: original.whoCanPinMessages,
      requireAdminApproval: original.requireAdminApproval,
      allowMemberRemoval: original.allowMemberRemoval,
      allowMemberReports: original.allowMemberReports,
      autoDeleteMessages: original.autoDeleteMessages,
      autoDeleteAfterDays: original.autoDeleteAfterDays,
      muteNewMembers: original.muteNewMembers,
      allowReactions: original.allowReactions,
      allowVoiceMessages: original.allowVoiceMessages,
      allowFileSharing: original.allowFileSharing,
      allowMentions: original.allowMentions,
      maxMessageLength: original.maxMessageLength,
      maxVoiceDuration: original.maxVoiceDuration,
      maxFileSize: original.maxFileSize,
      maxPinnedMessages: original.maxPinnedMessages,
    );
  }

  Future<void> _initializeUser() async {
    final user = _authService.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
        _isAdmin = widget.group.isAdmin(user.uid);
      });
    }
  }

  void _markAsChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<GradientThemeProvider>(context);

    if (!_isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Group Settings'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Admin Access Required',
                style: ResponsiveTypography.title1(context),
              ),
              const SizedBox(height: 8),
              Text(
                'Only admins can modify group settings',
                style: ResponsiveTypography.body2(context)
                    .copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Settings'),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: theme.currentGradient),
        ),
        actions: [
          if (_hasChanges)
            TextButton(
              onPressed: _isLoading ? null : _saveSettings,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPermissionsSection(),
          const SizedBox(height: 24),
          _buildModerationSection(),
          const SizedBox(height: 24),
          _buildAutoDeleteSection(),
          const SizedBox(height: 24),
          _buildMessageSettingsSection(),
          const SizedBox(height: 24),
          _buildMessageLimitsSection(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildPermissionsSection() {
    return _buildSection(
      icon: Icons.security,
      title: 'Permissions',
      children: [
        _buildPermissionDropdown(
          label: 'Who can send messages',
          value: _settings.whoCanMessage,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanMessage: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can share materials',
          value: _settings.whoCanShare,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanShare: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can invite members',
          value: _settings.whoCanInvite,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanInvite: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can upload materials',
          value: _settings.whoCanUploadMaterials,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanUploadMaterials: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can create battles',
          value: _settings.whoCanCreateBattles,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanCreateBattles: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can schedule sessions',
          value: _settings.whoCanScheduleSessions,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanScheduleSessions: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can change group info',
          value: _settings.whoCanChangeGroupInfo,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanChangeGroupInfo: value);
              _markAsChanged();
            });
          },
        ),
        const SizedBox(height: 12),
        _buildPermissionDropdown(
          label: 'Who can pin messages',
          value: _settings.whoCanPinMessages,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(whoCanPinMessages: value);
              _markAsChanged();
            });
          },
        ),
      ],
    );
  }

  Widget _buildModerationSection() {
    return _buildSection(
      icon: Icons.shield,
      title: 'Moderation',
      children: [
        _buildToggleTile(
          title: 'Require admin approval',
          subtitle: 'New members must be approved by an admin',
          value: _settings.requireAdminApproval,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(requireAdminApproval: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Mute new members',
          subtitle: 'Automatically mute new members for 24 hours',
          value: _settings.muteNewMembers,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(muteNewMembers: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Allow member removal',
          subtitle: 'Admins can remove members from the group',
          value: _settings.allowMemberRemoval,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowMemberRemoval: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Allow member reports',
          subtitle: 'Members can report abusive behavior',
          value: _settings.allowMemberReports,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowMemberReports: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Material approval required',
          subtitle: 'Admins must approve uploaded materials',
          value: _settings.materialApprovalRequired,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(materialApprovalRequired: value);
              _markAsChanged();
            });
          },
        ),
      ],
    );
  }

  Widget _buildAutoDeleteSection() {
    return _buildSection(
      icon: Icons.delete_sweep,
      title: 'Auto-Delete Messages',
      children: [
        _buildToggleTile(
          title: 'Enable auto-delete',
          subtitle: _settings.autoDeleteMessages
              ? 'Messages will be deleted after ${_settings.autoDeleteAfterDays} days'
              : 'Automatically delete old messages',
          value: _settings.autoDeleteMessages,
          onChanged: (value) {
            if (value && !_settings.autoDeleteMessages) {
              _showAutoDeleteWarning(() {
                setState(() {
                  _settings = _settings.copyWith(autoDeleteMessages: value);
                  _markAsChanged();
                });
              });
            } else {
              setState(() {
                _settings = _settings.copyWith(autoDeleteMessages: value);
                _markAsChanged();
              });
            }
          },
        ),
        if (_settings.autoDeleteMessages) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delete messages after',
                  style: ResponsiveTypography.body2(context),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _settings.autoDeleteAfterDays,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: [7, 14, 30, 60, 90].map((days) {
                    return DropdownMenuItem(
                      value: days,
                      child: Text('$days days'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _settings =
                            _settings.copyWith(autoDeleteAfterDays: value);
                        _markAsChanged();
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMessageSettingsSection() {
    return _buildSection(
      icon: Icons.chat_bubble_outline,
      title: 'Message Features',
      children: [
        _buildToggleTile(
          title: 'Allow reactions',
          subtitle: 'Members can react to messages with emojis',
          value: _settings.allowReactions,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowReactions: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Allow voice messages',
          subtitle: 'Members can send voice recordings',
          value: _settings.allowVoiceMessages,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowVoiceMessages: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Allow file sharing',
          subtitle: 'Members can upload and share files',
          value: _settings.allowFileSharing,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowFileSharing: value);
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildToggleTile(
          title: 'Allow @mentions',
          subtitle: 'Members can mention others with @username',
          value: _settings.allowMentions,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(allowMentions: value);
              _markAsChanged();
            });
          },
        ),
      ],
    );
  }

  Widget _buildMessageLimitsSection() {
    return _buildSection(
      icon: Icons.tune,
      title: 'Message Limits',
      children: [
        _buildSliderTile(
          title: 'Max message length',
          subtitle: '${_settings.maxMessageLength} characters',
          value: _settings.maxMessageLength.toDouble(),
          min: 100,
          max: 10000,
          divisions: 99,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(maxMessageLength: value.toInt());
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildSliderTile(
          title: 'Max voice duration',
          subtitle: '${_settings.maxVoiceDuration} seconds',
          value: _settings.maxVoiceDuration.toDouble(),
          min: 30,
          max: 300,
          divisions: 27,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(maxVoiceDuration: value.toInt());
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        _buildSliderTile(
          title: 'Max file size',
          subtitle:
              '${(_settings.maxFileSize / (1024 * 1024)).toStringAsFixed(0)} MB',
          value: (_settings.maxFileSize / (1024 * 1024)),
          min: 1,
          max: 100,
          divisions: 99,
          onChanged: (value) {
            setState(() {
              _settings = _settings.copyWith(
                maxFileSize: (value * 1024 * 1024).toInt(),
              );
              _markAsChanged();
            });
          },
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Max pinned messages',
                style: ResponsiveTypography.title2(context),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: _settings.maxPinnedMessages > 1
                        ? () {
                            setState(() {
                              _settings = _settings.copyWith(
                                maxPinnedMessages:
                                    _settings.maxPinnedMessages - 1,
                              );
                              _markAsChanged();
                            });
                          }
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      '${_settings.maxPinnedMessages}',
                      textAlign: TextAlign.center,
                      style: ResponsiveTypography.title1(context),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _settings.maxPinnedMessages < 20
                        ? () {
                            setState(() {
                              _settings = _settings.copyWith(
                                maxPinnedMessages:
                                    _settings.maxPinnedMessages + 1,
                              );
                              _markAsChanged();
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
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

  Widget _buildPermissionDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: ResponsiveTypography.body2(context),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: value,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Members')),
              DropdownMenuItem(value: 'admins', child: Text('Admins Only')),
              DropdownMenuItem(
                  value: 'approved', child: Text('Approved Members')),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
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
      onChanged: onChanged,
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: ResponsiveTypography.title2(context),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: ResponsiveTypography.body2(context)
                .copyWith(color: Colors.grey[600]),
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  void _showAutoDeleteWarning(VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text('Enable Auto-Delete?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Messages will be automatically deleted after the specified number of days.',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action affects all future messages. Existing messages will not be deleted.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSettings() async {
    if (_currentUserId == null) return;

    setState(() => _isLoading = true);

    try {
      await _groupService.updateGroupSettings(
        groupId: widget.group.id,
        adminId: _currentUserId!,
        newSettings: _settings,
      );

      if (mounted) {
        Navigator.pop(context, true); // Return true to refresh parent
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }

      Logger.info('Group settings updated for group: ${widget.group.id}');
    } catch (e) {
      Logger.error('Error saving group settings: $e');
      if (mounted) {
        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: _saveSettings,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
