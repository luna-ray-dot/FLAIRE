import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/admin/admin_notification_service.dart';
import '../../theme/app_theme.dart';
import 'package:intl/intl.dart';

/// 📢 Admin Messaging Tab
/// Allows admins to send notifications to users with sound
class AdminMessagingTab extends StatefulWidget {
  const AdminMessagingTab({super.key});

  @override
  State<AdminMessagingTab> createState() => _AdminMessagingTabState();
}

class _AdminMessagingTabState extends State<AdminMessagingTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AdminNotificationService _notificationService =
      AdminNotificationService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab Bar
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(10),
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: '📤 Send Message'),
              Tab(text: '📋 Sent History'),
            ],
          ),
        ),

        // Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _SendMessageView(notificationService: _notificationService),
              _SentHistoryView(notificationService: _notificationService),
            ],
          ),
        ),
      ],
    );
  }
}

/// Send Message View
class _SendMessageView extends StatefulWidget {
  final AdminNotificationService notificationService;

  const _SendMessageView({required this.notificationService});

  @override
  State<_SendMessageView> createState() => _SendMessageViewState();
}

class _SendMessageViewState extends State<_SendMessageView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _searchController = TextEditingController();

  NotificationTargetType _targetType = NotificationTargetType.individual;
  AdminNotificationType _notificationType = AdminNotificationType.announcement;
  NotificationPriority _priority = NotificationPriority.high;
  bool _withSound = true;
  bool _isSending = false;

  List<UserBasicInfo> _selectedUsers = [];
  List<UserBasicInfo> _searchResults = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Target Type Selection
            _buildSectionTitle('📍 Target Audience'),
            const SizedBox(height: 12),
            _buildTargetTypeSelector(),
            const SizedBox(height: 16),

            // User Selection (for individual/multiple)
            if (_targetType == NotificationTargetType.individual ||
                _targetType == NotificationTargetType.multipleUsers) ...[
              _buildSectionTitle('👥 Select Users'),
              const SizedBox(height: 12),
              _buildUserSearch(),
              const SizedBox(height: 8),
              _buildSelectedUsers(),
              const SizedBox(height: 16),
            ],

            // Notification Type
            _buildSectionTitle('📌 Notification Type'),
            const SizedBox(height: 12),
            _buildNotificationTypeSelector(),
            const SizedBox(height: 16),

            // Message Content
            _buildSectionTitle('✉️ Message Content'),
            const SizedBox(height: 12),
            _buildTitleField(),
            const SizedBox(height: 12),
            _buildBodyField(),
            const SizedBox(height: 16),

            // Settings
            _buildSectionTitle('⚙️ Settings'),
            const SizedBox(height: 12),
            _buildSettingsRow(),
            const SizedBox(height: 24),

            // Send Button
            _buildSendButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildTargetTypeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildTargetChip(
          NotificationTargetType.individual,
          '👤 Single User',
          Icons.person,
        ),
        _buildTargetChip(
          NotificationTargetType.multipleUsers,
          '👥 Multiple Users',
          Icons.people,
        ),
        _buildTargetChip(
          NotificationTargetType.allUsers,
          '🌍 All Users',
          Icons.public,
        ),
        _buildTargetChip(
          NotificationTargetType.verifiedCreators,
          '✓ Verified Creators',
          Icons.verified,
        ),
      ],
    );
  }

  Widget _buildTargetChip(
    NotificationTargetType type,
    String label,
    IconData icon,
  ) {
    final isSelected = _targetType == type;
    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isSelected ? Colors.white : Colors.white54,
          ),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.white70,
        fontSize: 12,
      ),
      selectedColor: AppTheme.primaryColor,
      backgroundColor: Colors.white.withValues(alpha: 0.1),
      checkmarkColor: Colors.white,
      onSelected: (selected) {
        setState(() {
          _targetType = type;
          if (type != NotificationTargetType.individual &&
              type != NotificationTargetType.multipleUsers) {
            _selectedUsers.clear();
          }
        });
      },
    );
  }

  Widget _buildUserSearch() {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search users by name or email...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            prefixIcon: const Icon(Icons.search, color: Colors.white54),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  )
                : null,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: _onSearchChanged,
        ),
        if (_searchResults.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1F38),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                final user = _searchResults[index];
                final isSelected = _selectedUsers.any((u) => u.id == user.id);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        AppTheme.primaryColor.withValues(alpha: 0.2),
                    backgroundImage: user.avatarUrl != null
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                    child: user.avatarUrl == null
                        ? Text(
                            user.displayName[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          )
                        : null,
                  ),
                  title: Row(
                    children: [
                      Text(
                        user.displayName,
                        style: const TextStyle(color: Colors.white),
                      ),
                      if (user.isVerifiedCreator) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            color: Colors.blue, size: 16),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    user.email,
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : const Icon(Icons.add_circle_outline,
                          color: Colors.white54),
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedUsers.removeWhere((u) => u.id == user.id);
                      } else {
                        if (_targetType == NotificationTargetType.individual) {
                          _selectedUsers = [user];
                        } else {
                          _selectedUsers.add(user);
                        }
                      }
                    });
                  },
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  void _onSearchChanged(String query) async {
    if (query.length < 2) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isSearching = true);

    try {
      final results = await widget.notificationService.searchUsers(query);
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      setState(() => _isSearching = false);
    }
  }

  Widget _buildSelectedUsers() {
    if (_selectedUsers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_add, color: Colors.white.withValues(alpha: 0.3)),
            const SizedBox(width: 8),
            Text(
              'No users selected',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _selectedUsers.map((user) {
        return Chip(
          avatar: CircleAvatar(
            backgroundColor: AppTheme.primaryColor,
            child: Text(
              user.displayName[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          label: Text(user.displayName),
          labelStyle: const TextStyle(color: Colors.white),
          backgroundColor: Colors.white.withValues(alpha: 0.1),
          deleteIcon: const Icon(Icons.close, size: 18),
          deleteIconColor: Colors.white54,
          onDeleted: () {
            setState(() {
              _selectedUsers.removeWhere((u) => u.id == user.id);
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildNotificationTypeSelector() {
    return DropdownButtonFormField<AdminNotificationType>(
      initialValue: _notificationType,
      dropdownColor: const Color(0xFF1A1F38),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      items: AdminNotificationType.values.map((type) {
        return DropdownMenuItem(
          value: type,
          child: Row(
            children: [
              Icon(_getTypeIcon(type), color: _getTypeColor(type), size: 20),
              const SizedBox(width: 8),
              Text(_getTypeName(type)),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) setState(() => _notificationType = value);
      },
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Title',
        labelStyle: const TextStyle(color: Colors.white54),
        hintText: 'Enter notification title...',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        prefixIcon: const Icon(Icons.title, color: Colors.white54),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a title';
        }
        return null;
      },
    );
  }

  Widget _buildBodyField() {
    return TextFormField(
      controller: _bodyController,
      style: const TextStyle(color: Colors.white),
      maxLines: 4,
      decoration: InputDecoration(
        labelText: 'Message',
        labelStyle: const TextStyle(color: Colors.white54),
        hintText: 'Enter your message...',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        alignLabelWithHint: true,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a message';
        }
        return null;
      },
    );
  }

  Widget _buildSettingsRow() {
    return Row(
      children: [
        // Sound Toggle
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _withSound ? Icons.volume_up : Icons.volume_off,
                  color: _withSound ? Colors.green : Colors.white54,
                ),
                const SizedBox(width: 8),
                const Text('Sound', style: TextStyle(color: Colors.white70)),
                const Spacer(),
                Switch(
                  value: _withSound,
                  onChanged: (value) => setState(() => _withSound = value),
                  activeTrackColor: AppTheme.primaryColor,
                  activeThumbColor: Colors.white,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Priority
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<NotificationPriority>(
                value: _priority,
                isExpanded: true,
                dropdownColor: const Color(0xFF1A1F38),
                style: const TextStyle(color: Colors.white),
                items: NotificationPriority.values.map((p) {
                  return DropdownMenuItem(
                    value: p,
                    child: Row(
                      children: [
                        Icon(
                          _getPriorityIcon(p),
                          color: _getPriorityColor(p),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(_getPriorityName(p)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _priority = value);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isSending ? null : _sendNotification,
        icon: _isSending
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send),
        label: Text(_isSending ? 'Sending...' : 'Send Notification'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate user selection for individual/multiple
    if ((_targetType == NotificationTargetType.individual ||
            _targetType == NotificationTargetType.multipleUsers) &&
        _selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one user'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final adminId = authProvider.user?.id ?? '';
      final adminName = authProvider.user?.displayName ?? 'Admin';

      NotificationResult result;

      switch (_targetType) {
        case NotificationTargetType.individual:
          result = await widget.notificationService.sendToUser(
            userId: _selectedUsers.first.id,
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            adminId: adminId,
            adminName: adminName,
            type: _notificationType,
            withSound: _withSound,
            priority: _priority,
          );
          break;

        case NotificationTargetType.multipleUsers:
          result = await widget.notificationService.sendToMultipleUsers(
            userIds: _selectedUsers.map((u) => u.id).toList(),
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            adminId: adminId,
            adminName: adminName,
            type: _notificationType,
            withSound: _withSound,
            priority: _priority,
          );
          break;

        case NotificationTargetType.allUsers:
          result = await widget.notificationService.broadcast(
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            adminId: adminId,
            adminName: adminName,
            type: _notificationType,
            withSound: _withSound,
            priority: _priority,
          );
          break;

        case NotificationTargetType.verifiedCreators:
          result = await widget.notificationService.sendToVerifiedCreators(
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            adminId: adminId,
            adminName: adminName,
            type: _notificationType,
            withSound: _withSound,
            priority: _priority,
          );
          break;

        default:
          result = NotificationResult.failure('Invalid target type');
      }

      setState(() => _isSending = false);

      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(result.message)),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );

        // Clear form
        _titleController.clear();
        _bodyController.clear();
        _selectedUsers.clear();
        setState(() {});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Helper methods
  IconData _getTypeIcon(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return Icons.campaign;
      case AdminNotificationType.systemUpdate:
        return Icons.system_update;
      case AdminNotificationType.promotion:
        return Icons.local_offer;
      case AdminNotificationType.warning:
        return Icons.warning;
      case AdminNotificationType.accountUpdate:
        return Icons.account_circle;
      case AdminNotificationType.featureUpdate:
        return Icons.new_releases;
      case AdminNotificationType.maintenance:
        return Icons.build;
      case AdminNotificationType.custom:
        return Icons.message;
    }
  }

  Color _getTypeColor(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return Colors.blue;
      case AdminNotificationType.systemUpdate:
        return Colors.purple;
      case AdminNotificationType.promotion:
        return Colors.orange;
      case AdminNotificationType.warning:
        return Colors.red;
      case AdminNotificationType.accountUpdate:
        return Colors.teal;
      case AdminNotificationType.featureUpdate:
        return Colors.green;
      case AdminNotificationType.maintenance:
        return Colors.amber;
      case AdminNotificationType.custom:
        return Colors.grey;
    }
  }

  String _getTypeName(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return 'Announcement';
      case AdminNotificationType.systemUpdate:
        return 'System Update';
      case AdminNotificationType.promotion:
        return 'Promotion';
      case AdminNotificationType.warning:
        return 'Warning';
      case AdminNotificationType.accountUpdate:
        return 'Account Update';
      case AdminNotificationType.featureUpdate:
        return 'Feature Update';
      case AdminNotificationType.maintenance:
        return 'Maintenance';
      case AdminNotificationType.custom:
        return 'Custom Message';
    }
  }

  IconData _getPriorityIcon(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Icons.error;
      case NotificationPriority.high:
        return Icons.priority_high;
      case NotificationPriority.normal:
        return Icons.remove;
      case NotificationPriority.low:
        return Icons.arrow_downward;
    }
  }

  Color _getPriorityColor(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Colors.red;
      case NotificationPriority.high:
        return Colors.orange;
      case NotificationPriority.normal:
        return Colors.blue;
      case NotificationPriority.low:
        return Colors.grey;
    }
  }

  String _getPriorityName(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return 'Critical';
      case NotificationPriority.high:
        return 'High';
      case NotificationPriority.normal:
        return 'Normal';
      case NotificationPriority.low:
        return 'Low';
    }
  }
}

/// Sent History View
class _SentHistoryView extends StatefulWidget {
  final AdminNotificationService notificationService;

  const _SentHistoryView({required this.notificationService});

  @override
  State<_SentHistoryView> createState() => _SentHistoryViewState();
}

class _SentHistoryViewState extends State<_SentHistoryView> {
  List<AdminNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      _notifications = await widget.notificationService.getSentNotifications();
    } catch (e) {
      // Handle error
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    if (_notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off, color: Colors.white24, size: 64),
            const SizedBox(height: 16),
            const Text(
              'No notifications sent yet',
              style: TextStyle(color: Colors.white54, fontSize: 18),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          return _buildNotificationCard(_notifications[index]);
        },
      ),
    );
  }

  Widget _buildNotificationCard(AdminNotification notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        _getTypeColor(notification.type).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getTypeIcon(notification.type),
                    color: _getTypeColor(notification.type),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatDate(notification.sentAt),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildTargetBadge(
                    notification.targetType, notification.targetUserIds.length),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              notification.body,
              style: const TextStyle(color: Colors.white70),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  notification.withSound ? Icons.volume_up : Icons.volume_off,
                  color: Colors.white38,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  notification.withSound ? 'With sound' : 'Silent',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const SizedBox(width: 16),
                Icon(Icons.person, color: Colors.white38, size: 16),
                const SizedBox(width: 4),
                Text(
                  'By ${notification.senderName}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetBadge(NotificationTargetType targetType, int count) {
    String label;
    Color color;

    switch (targetType) {
      case NotificationTargetType.individual:
        label = '1 user';
        color = Colors.blue;
        break;
      case NotificationTargetType.multipleUsers:
        label = '$count users';
        color = Colors.purple;
        break;
      case NotificationTargetType.allUsers:
        label = 'All users';
        color = Colors.green;
        break;
      case NotificationTargetType.verifiedCreators:
        label = 'Creators';
        color = Colors.orange;
        break;
      default:
        label = '$count';
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  IconData _getTypeIcon(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return Icons.campaign;
      case AdminNotificationType.systemUpdate:
        return Icons.system_update;
      case AdminNotificationType.promotion:
        return Icons.local_offer;
      case AdminNotificationType.warning:
        return Icons.warning;
      case AdminNotificationType.accountUpdate:
        return Icons.account_circle;
      case AdminNotificationType.featureUpdate:
        return Icons.new_releases;
      case AdminNotificationType.maintenance:
        return Icons.build;
      case AdminNotificationType.custom:
        return Icons.message;
    }
  }

  Color _getTypeColor(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return Colors.blue;
      case AdminNotificationType.systemUpdate:
        return Colors.purple;
      case AdminNotificationType.promotion:
        return Colors.orange;
      case AdminNotificationType.warning:
        return Colors.red;
      case AdminNotificationType.accountUpdate:
        return Colors.teal;
      case AdminNotificationType.featureUpdate:
        return Colors.green;
      case AdminNotificationType.maintenance:
        return Colors.amber;
      case AdminNotificationType.custom:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy • HH:mm').format(date);
  }
}
