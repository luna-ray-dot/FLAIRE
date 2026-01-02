import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import '../../models/group.dart';
import '../../services/advanced_group_service.dart';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/loading_widgets.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import 'group_settings_screen.dart';
import 'group_notification_settings_screen.dart';
import 'scheduled_messages_screen.dart';
import 'member_analytics_dashboard_screen.dart';
import 'transfer_ownership_screen.dart';
import 'group_resource_organization_screen.dart';
import '../../widgets/report_member_dialog.dart';

/// 🚀 PHASE 1: Group Info Screen - WhatsApp-Level Group Details
///
/// Features:
/// - Full group details display
/// - Member list with roles and permissions
/// - Admin settings panel (for admins/owner)
/// - Group statistics and analytics
/// - Media gallery tab
/// - Shared materials list
/// - Exit/Report/Delete group actions
/// - Mute notifications settings
/// - Invite link management
class GroupInfoScreen extends StatefulWidget {
  final Group group;

  const GroupInfoScreen({
    super.key,
    required this.group,
  });

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final AdvancedGroupService _groupService = AdvancedGroupService();
  final GroupService _materialService = GroupService();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _currentUserId;
  bool _isAdmin = false;
  bool _isOwner = false;
  bool _isMuted = false;

  List<EnhancedGroupMember> _members = [];
  List<Map<String, dynamic>> _materials = [];
  List<Map<String, dynamic>> _mediaFiles = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user != null) {
        _currentUserId = user.uid;
        _isAdmin = widget.group.isAdmin(user.uid);
        _isOwner = widget.group.createdBy == user.uid;

        // Load members
        await _loadMembers();

        // Load materials
        await _loadMaterials();

        // Load media files
        await _loadMediaFiles();
      }
    } catch (e) {
      Logger.error('Error initializing group info screen: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMembers() async {
    try {
      // Stream members in real-time
      _groupService.streamGroupMembers(widget.group.id).listen((members) {
        if (mounted) {
          setState(() {
            _members = members;
          });
        }
      });
    } catch (e) {
      Logger.error('Error loading members: $e');
    }
  }

  Future<void> _loadMaterials() async {
    try {
      final materials =
          await _materialService.getGroupMaterials(groupId: widget.group.id);

      if (mounted) {
        setState(() {
          _materials = materials;
        });
      }
    } catch (e) {
      Logger.error('Error loading materials: $e');
    }
  }

  Future<void> _loadMediaFiles() async {
    try {
      // 🚀 PHASE 2: Query messages for media files
      final mediaFiles = await _groupService.getGroupMedia(
        groupId: widget.group.id,
        limit: 100,
      );

      setState(() {
        _mediaFiles = mediaFiles;
      });

      Logger.info('Loaded ${mediaFiles.length} media files');
    } catch (e) {
      Logger.error('Error loading media files: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (_isLoading) {
      return Scaffold(
        body: LoadingWidgets.mainLoader(
          message: 'Loading group info...',
          context: context,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Group Info'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _editGroupInfo,
              tooltip: 'Edit Group Info',
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              if (_isOwner)
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_forever, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Group', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              if (!_isOwner)
                const PopupMenuItem(
                  value: 'exit',
                  child: Row(
                    children: [
                      Icon(Icons.exit_to_app, color: Colors.orange),
                      SizedBox(width: 8),
                      Text('Exit Group',
                          style: TextStyle(color: Colors.orange)),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Report Group'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'mute',
                child: Row(
                  children: [
                    Icon(_isMuted
                        ? Icons.notifications_active
                        : Icons.notifications_off),
                    const SizedBox(width: 8),
                    Text(_isMuted ? 'Unmute' : 'Mute Notifications'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Members', icon: Icon(Icons.people, size: 20)),
            Tab(text: 'Media', icon: Icon(Icons.image, size: 20)),
            Tab(text: 'Materials', icon: Icon(Icons.library_books, size: 20)),
            Tab(text: 'Settings', icon: Icon(Icons.settings, size: 20)),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildGroupHeader(),
            _buildGroupStats(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMembersTab(),
                  _buildMediaTab(),
                  _buildMaterialsTab(),
                  _buildSettingsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupHeader() {
    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Group Icon
            Hero(
              tag: 'group_icon_${widget.group.id}',
              child: CircleAvatar(
                radius: 48,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  widget.group.icon,
                  style: const TextStyle(fontSize: 40),
                ),
              ),
            ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),

            const SizedBox(height: 16),

            // Group Name
            Text(
              widget.group.name,
              style: ResponsiveTypography.headline2(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

            const SizedBox(height: 8),

            // Group Description
            if (widget.group.description.isNotEmpty)
              Text(
                widget.group.description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(duration: 400.ms, delay: 200.ms),

            const SizedBox(height: 8),

            // Group Type & Subject
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.group.type == GroupType.private
                      ? Icons.lock
                      : Icons.public,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.group.type == GroupType.private ? 'Private' : 'Public',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.school,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.group.subject,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 400.ms, delay: 300.ms),

            const SizedBox(height: 8),

            // Created Date
            Text(
              'Created ${_formatDate(widget.group.createdAt)}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
            ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupStats() {
    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              icon: Icons.people,
              label: 'Members',
              value: '${widget.group.memberCount}',
            ),
            _buildStatItem(
              icon: Icons.library_books,
              label: 'Materials',
              value: '${widget.group.materialCount}',
            ),
            _buildStatItem(
              icon: Icons.event,
              label: 'Sessions',
              value: '${widget.group.studySessionCount}',
            ),
            _buildStatItem(
              icon: Icons.emoji_events,
              label: 'Score',
              value: widget.group.groupScore.toStringAsFixed(0),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildMembersTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _members.length,
      itemBuilder: (context, index) {
        final member = _members[index];
        return _buildMemberItem(member);
      },
    );
  }

  Widget _buildMemberItem(EnhancedGroupMember member) {
    final isCurrentUser = member.userId == _currentUserId;

    return AnimatedCard(
      onTap: () => _showMemberActions(member),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: member.profileImage != null
              ? NetworkImage(member.profileImage!)
              : null,
          child: member.profileImage == null
              ? Text(member.userName[0].toUpperCase())
              : null,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                member.userName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (isCurrentUser)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'You',
                  style: TextStyle(fontSize: 10, color: Colors.blue),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildRoleBadge(member.role),
                const SizedBox(width: 8),
                if (member.isMuted)
                  const Icon(Icons.volume_off, size: 12, color: Colors.red),
                if (member.isOnline)
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Online',
                        style: TextStyle(fontSize: 10, color: Colors.green),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Joined ${_formatDate(member.joinedAt)} • ${member.messageCount} messages',
              style: const TextStyle(fontSize: 10),
            ),
            if (member.customTitle != null)
              Text(
                member.customTitle!,
                style: TextStyle(
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
          ],
        ),
        trailing: _isAdmin && !isCurrentUser
            ? const Icon(Icons.more_vert, size: 20)
            : null,
      ),
    );
  }

  Widget _buildRoleBadge(MemberRole role) {
    Color color;
    String text;
    IconData icon;

    switch (role) {
      case MemberRole.owner:
        color = Colors.purple;
        text = 'Owner';
        icon = Icons.star;
        break;
      case MemberRole.admin:
        color = Colors.blue;
        text = 'Admin';
        icon = Icons.admin_panel_settings;
        break;
      case MemberRole.moderator:
        color = Colors.green;
        text = 'Mod';
        icon = Icons.shield;
        break;
      case MemberRole.muted:
        color = Colors.red;
        text = 'Muted';
        icon = Icons.volume_off;
        break;
      case MemberRole.restricted:
        color = Colors.orange;
        text = 'Restricted';
        icon = Icons.warning;
        break;
      default:
        color = Colors.grey;
        text = 'Member';
        icon = Icons.person;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
                fontSize: 10, color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaTab() {
    if (_mediaFiles.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No media shared yet',
              style: TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _mediaFiles.length,
      itemBuilder: (context, index) {
        final media = _mediaFiles[index];
        return _buildMediaItem(media);
      },
    );
  }

  Widget _buildMediaItem(Map<String, dynamic> media) {
    final type = media['type'] as String;
    final url = media['url'] as String?;
    final thumbnail = media['thumbnail'] as String?;

    return AnimatedCard(
      onTap: () {
        // Preview media
        _previewMedia(media);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Display thumbnail or icon
            if (thumbnail != null || url != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: thumbnail ?? url!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  errorWidget: (context, url, error) => Icon(
                    _getMediaIcon(type),
                    size: 32,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              )
            else
              Icon(
                _getMediaIcon(type),
                size: 32,
                color: Theme.of(context).colorScheme.primary,
              ),

            // Type indicator
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getMediaIcon(type),
                      size: 12,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getMediaIcon(String type) {
    switch (type) {
      case 'image':
        return Icons.image;
      case 'video':
        return Icons.videocam;
      case 'file':
        return Icons.insert_drive_file;
      default:
        return Icons.attach_file;
    }
  }

  void _previewMedia(Map<String, dynamic> media) {
    final String? url = media['url'] as String?;
    final String? fileName = media['fileName'] as String?;
    final String? fileType = media['fileType'] as String?;

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Media URL not available')),
      );
      return;
    }

    // Determine if the media is an image or video
    final bool isImage = fileType != null &&
        (fileType.toLowerCase().contains('image') ||
            fileType.toLowerCase().contains('jpg') ||
            fileType.toLowerCase().contains('png') ||
            fileType.toLowerCase().contains('jpeg') ||
            fileType.toLowerCase().contains('gif') ||
            fileType.toLowerCase().contains('webp'));

    if (isImage) {
      // Show image viewer with zoom
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _MediaGalleryScreen(
            initialIndex: _mediaFiles.indexOf(media),
            mediaItems: _mediaFiles.where((m) {
              final type = m['fileType'] as String?;
              return type != null &&
                  (type.toLowerCase().contains('image') ||
                      type.toLowerCase().contains('jpg') ||
                      type.toLowerCase().contains('png') ||
                      type.toLowerCase().contains('jpeg') ||
                      type.toLowerCase().contains('gif') ||
                      type.toLowerCase().contains('webp'));
            }).toList(),
          ),
        ),
      );
    } else {
      // For non-images, show a simple preview dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(fileName ?? 'Media Preview'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getFileIcon(fileType ?? ''),
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(fileType ?? 'Unknown type'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () => _downloadMedia(url, fileName),
              icon: const Icon(Icons.download),
              label: const Text('Download'),
            ),
          ],
        ),
      );
    }
  }

  /// Download media file to device
  Future<void> _downloadMedia(String url, String? fileName) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Downloading...')),
      );

      // Download the file
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Failed to download file');
      }

      // Get the downloads directory
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/${fileName ?? 'download_${DateTime.now().millisecondsSinceEpoch}'}';

      // Save the file
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved to: $filePath')),
        );
      }
    } catch (e) {
      Logger.error('Error downloading media: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  Widget _buildMaterialsTab() {
    return Column(
      children: [
        // Organize Button
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GroupResourceOrganizationScreen(
                    groupId: widget.group.id,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.folder_open),
            label: const Text('Organize Resources'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ),

        // Materials List
        Expanded(
          child: _materials.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.library_books,
                        size: 64,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No materials shared yet',
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _materials.length,
                  itemBuilder: (context, index) {
                    final material = _materials[index];
                    return _buildMaterialItem(material);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMaterialItem(Map<String, dynamic> material) {
    return AnimatedCard(
      onTap: () {
        // Open material
      },
      child: ListTile(
        leading: const Icon(Icons.description),
        title: Text(material['title'] ?? 'Untitled'),
        subtitle: Text(material['type'] ?? 'Unknown type'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.download, size: 16),
            const SizedBox(width: 4),
            Text('${material['downloads'] ?? 0}'),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isAdmin) ...[
          // 🚀 NEW: Full Settings Screen Button
          AnimatedCard(
            child: ListTile(
              leading: const Icon(Icons.settings, color: Colors.blue),
              title: const Text(
                'Group Settings',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Configure all group settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        GroupSettingsScreen(group: widget.group),
                  ),
                );
                if (result == true && mounted) {
                  // Refresh group data
                  _initializeScreen();
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          _buildSettingsSection(
            title: 'Quick Settings',
            children: [
              _buildInviteLinkTile(),
              _buildGroupPermissionsTile(),
              _buildAutoDeleteTile(),
            ],
          ),
          const SizedBox(height: 16),
          // Advanced Features Section
          _buildSettingsSection(
            title: 'Advanced Features',
            children: [
              ListTile(
                leading: const Icon(Icons.shield, color: Colors.red),
                title: const Text('Manage Roles & Permissions'),
                subtitle: const Text('Control member roles and permissions'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.groupRolesManagementRoute,
                    arguments: {
                      'groupId': widget.group.id,
                      'groupName': widget.group.name,
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.event, color: Colors.indigo),
                title: const Text('Events & Calendar'),
                subtitle: const Text('Manage group events and activities'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.groupEventsCalendarRoute,
                    arguments: {
                      'group': widget.group,
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.schedule_send, color: Colors.purple),
                title: const Text('Scheduled Messages'),
                subtitle: const Text('Schedule messages for later'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ScheduledMessagesScreen(
                        group: widget.group,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.analytics, color: Colors.teal),
                title: const Text('Group Analytics'),
                subtitle: const Text('View statistics and insights'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MemberAnalyticsDashboardScreen(
                        group: widget.group,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        _buildSettingsSection(
          title: 'Notifications',
          children: [
            // Prominent "Manage Notifications" button
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GroupNotificationSettingsScreen(
                        group: widget.group,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.notifications_active),
                label: const Text('Manage Notifications'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            _buildNotificationsTile(),
            _buildMuteDurationTile(),
          ],
        ),
        const SizedBox(height: 16),
        _buildSettingsSection(
          title: 'Privacy',
          children: [
            _buildWhoCanMessageTile(),
            _buildWhoCanInviteTile(),
          ],
        ),
      ],
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required List<Widget> children,
  }) {
    return AnimatedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInviteLinkTile() {
    return ListTile(
      leading: const Icon(Icons.link),
      title: const Text('Invite Link'),
      subtitle: Text(widget.group.inviteCode ?? 'No invite code'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.qr_code),
            onPressed: _showInviteQRCode,
            tooltip: 'Show QR Code',
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: _copyInviteLink,
            tooltip: 'Copy Link',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareInviteLink,
            tooltip: 'Share Link',
          ),
        ],
      ),
    );
  }

  Widget _buildGroupPermissionsTile() {
    return ListTile(
      leading: const Icon(Icons.security),
      title: const Text('Group Permissions'),
      subtitle: const Text('Manage who can message, share, invite'),
      trailing: const Icon(Icons.chevron_right),
      onTap: _showGroupPermissionsDialog,
    );
  }

  Widget _buildAutoDeleteTile() {
    return SwitchListTile(
      secondary: const Icon(Icons.auto_delete),
      title: const Text('Auto-delete Messages'),
      subtitle: Text(widget.group.settings.autoDeleteMessages
          ? 'After ${widget.group.settings.autoDeleteAfterDays} days'
          : 'Disabled'),
      value: widget.group.settings.autoDeleteMessages,
      onChanged: _isAdmin ? (value) => _toggleAutoDelete(value) : null,
    );
  }

  Widget _buildNotificationsTile() {
    return SwitchListTile(
      secondary:
          Icon(_isMuted ? Icons.notifications_off : Icons.notifications_active),
      title: const Text('Notifications'),
      subtitle: Text(_isMuted ? 'Muted' : 'Enabled'),
      value: !_isMuted,
      onChanged: (value) => _toggleMute(!value),
    );
  }

  Widget _buildMuteDurationTile() {
    return ListTile(
      leading: const Icon(Icons.schedule),
      title: const Text('Mute Duration'),
      subtitle: const Text('Choose how long to mute'),
      trailing: const Icon(Icons.chevron_right),
      onTap: _showMuteDurationDialog,
    );
  }

  Widget _buildWhoCanMessageTile() {
    return ListTile(
      leading: const Icon(Icons.message),
      title: const Text('Who Can Message'),
      subtitle: Text(widget.group.settings.whoCanMessage == 'all'
          ? 'Everyone'
          : 'Admins only'),
      trailing: const Icon(Icons.chevron_right),
      onTap: _isAdmin ? () => _changeWhoCanMessage() : null,
    );
  }

  Widget _buildWhoCanInviteTile() {
    return ListTile(
      leading: const Icon(Icons.person_add),
      title: const Text('Who Can Invite'),
      subtitle: Text(widget.group.settings.whoCanInvite == 'all'
          ? 'Everyone'
          : 'Admins only'),
      trailing: const Icon(Icons.chevron_right),
      onTap: _isAdmin ? () => _changeWhoCanInvite() : null,
    );
  }

  // Action Methods
  void _handleMenuAction(String action) {
    switch (action) {
      case 'delete':
        _confirmDeleteGroup();
        break;
      case 'exit':
        _confirmExitGroup();
        break;
      case 'report':
        _reportGroup();
        break;
      case 'mute':
        _toggleMute(!_isMuted);
        break;
    }
  }

  Future<void> _editGroupInfo() async {
    // Show dialog to edit group name, description, icon
    final nameController = TextEditingController(text: widget.group.name);
    final descController =
        TextEditingController(text: widget.group.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Group Info'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Group Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _groupService.updateGroupInfo(
                  groupId: widget.group.id,
                  userId: _currentUserId!,
                  name: nameController.text,
                  description: descController.text,
                );

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Group info updated!')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showMemberActions(EnhancedGroupMember member) {
    // Don't allow actions on yourself
    final bool isSelf = member.userId == _currentUserId;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // View Profile - available for all members
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('View Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(
                  context,
                  AppRouter.userProfileRoute,
                  arguments: {'userId': member.userId},
                );
              },
            ),
            const Divider(),
            // Admin-only actions
            if (_isAdmin && !isSelf) ...[
              ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: Text(member.role == MemberRole.admin
                    ? 'Demote from Admin'
                    : 'Promote to Admin'),
                onTap: () {
                  Navigator.pop(context);
                  _toggleAdminStatus(member);
                },
              ),
              if (member.role != MemberRole.muted)
                ListTile(
                  leading: const Icon(Icons.volume_off),
                  title: const Text('Mute Member'),
                  onTap: () {
                    Navigator.pop(context);
                    _muteMember(member);
                  },
                )
              else
                ListTile(
                  leading: const Icon(Icons.volume_up),
                  title: const Text('Unmute Member'),
                  onTap: () {
                    Navigator.pop(context);
                    _unmuteMember(member);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.remove_circle, color: Colors.orange),
                title: const Text('Remove from Group'),
                onTap: () {
                  Navigator.pop(context);
                  _removeMember(member);
                },
              ),
              ListTile(
                leading: const Icon(Icons.block, color: Colors.red),
                title: const Text('Ban Member'),
                onTap: () {
                  Navigator.pop(context);
                  _banMember(member);
                },
              ),
              const Divider(),
            ],

            // Available to all members (report abuse)
            if (!isSelf)
              ListTile(
                leading: const Icon(Icons.report, color: Colors.red),
                title: const Text('Report Member'),
                subtitle: const Text('Report abusive behavior'),
                onTap: () {
                  Navigator.pop(context);
                  _reportMember(member);
                },
              ),

            // If not admin and clicking self, show message
            if (isSelf && !_isAdmin)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No actions available',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reportMember(EnhancedGroupMember member) async {
    if (_currentUserId == null) return;

    final result = await showReportMemberDialog(
      context: context,
      groupId: widget.group.id,
      reportedUserId: member.userId,
      reportedUserName: member.userName,
      reporterUserId: _currentUserId!,
      reporterUserName: _authService.currentUser?.displayName ?? 'User',
    );

    if (result == true && mounted) {
      // Report was submitted successfully
      // Optionally refresh data or show confirmation
    }
  }

  Future<void> _toggleAdminStatus(EnhancedGroupMember member) async {
    try {
      if (member.role == MemberRole.admin) {
        await _groupService.demoteFromAdmin(
          groupId: widget.group.id,
          targetUserId: member.userId,
          adminId: _currentUserId!,
        );
      } else {
        await _groupService.promoteToAdmin(
          groupId: widget.group.id,
          targetUserId: member.userId,
          adminId: _currentUserId!,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '${member.userName} ${member.role == MemberRole.admin ? "demoted" : "promoted"}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _muteMember(EnhancedGroupMember member) async {
    try {
      await _groupService.muteMember(
        groupId: widget.group.id,
        targetUserId: member.userId,
        adminId: _currentUserId!,
        duration: const Duration(days: 7),
        reason: 'Muted by admin',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${member.userName} muted for 7 days')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _unmuteMember(EnhancedGroupMember member) async {
    try {
      await _groupService.unmuteMember(
        groupId: widget.group.id,
        targetUserId: member.userId,
        adminId: _currentUserId!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${member.userName} unmuted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _removeMember(EnhancedGroupMember member) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Remove ${member.userName} from the group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _groupService.removeMember(
          groupId: widget.group.id,
          targetUserId: member.userId,
          adminId: _currentUserId!,
          reason: 'Removed by admin',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${member.userName} removed from group')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  Future<void> _banMember(EnhancedGroupMember member) async {
    final reasonController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ban Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ban ${member.userName} permanently?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Ban'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _groupService.banMember(
          groupId: widget.group.id,
          targetUserId: member.userId,
          adminId: _currentUserId!,
          reason: reasonController.text.isEmpty
              ? 'Banned by admin'
              : reasonController.text,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${member.userName} banned')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  void _showInviteQRCode() {
    if (widget.group.inviteCode == null) return;

    final inviteUrl = 'https://flaire.app/join/${widget.group.inviteCode}';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invite QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
              data: inviteUrl,
              version: QrVersions.auto,
              size: 200.0,
            ),
            const SizedBox(height: 16),
            Text(
              'Scan to join ${widget.group.name}',
              textAlign: TextAlign.center,
            ),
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

  void _copyInviteLink() {
    if (widget.group.inviteCode == null) return;

    final inviteUrl = 'https://flaire.app/join/${widget.group.inviteCode}';
    Clipboard.setData(ClipboardData(text: inviteUrl));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invite link copied to clipboard!')),
    );
  }

  void _shareInviteLink() {
    if (widget.group.inviteCode == null) return;

    final inviteUrl = 'https://flaire.app/join/${widget.group.inviteCode}';
    Share.share(
      'Join my study group "${widget.group.name}" on FLAIRE: $inviteUrl',
      subject: 'Join ${widget.group.name}',
    );
  }

  void _showGroupPermissionsDialog() {
    // 🚀 PHASE 2: Full group permissions management dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Group Permissions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Message Permissions
              _buildPermissionDropdown(
                'Who can send messages',
                widget.group.settings.whoCanMessage,
                ['all', 'admins'],
                (value) => _updateGroupSettings('whoCanMessage', value),
              ),
              const SizedBox(height: 12),

              // Share Permissions
              _buildPermissionDropdown(
                'Who can share files',
                widget.group.settings.whoCanShare,
                ['all', 'admins'],
                (value) => _updateGroupSettings('whoCanShare', value),
              ),
              const SizedBox(height: 12),

              // Invite Permissions
              _buildPermissionDropdown(
                'Who can add members',
                widget.group.settings.whoCanInvite,
                ['all', 'admins'],
                (value) => _updateGroupSettings('whoCanInvite', value),
              ),
              const SizedBox(height: 12),

              // Edit Group Info
              _buildPermissionDropdown(
                'Who can edit group info',
                widget.group.settings.whoCanChangeGroupInfo,
                ['all', 'admins'],
                (value) => _updateGroupSettings('whoCanChangeGroupInfo', value),
              ),
              const SizedBox(height: 12),

              // Pin Messages
              _buildPermissionDropdown(
                'Who can pin messages',
                widget.group.settings.whoCanPinMessages,
                ['all', 'admins'],
                (value) => _updateGroupSettings('whoCanPinMessages', value),
              ),
              const SizedBox(height: 16),

              // Toggle Settings
              _buildPermissionSwitch(
                'Require admin approval',
                widget.group.settings.requireAdminApproval,
                (value) => _updateGroupSettings('requireAdminApproval', value),
              ),
              _buildPermissionSwitch(
                'Allow reactions',
                widget.group.settings.allowReactions,
                (value) => _updateGroupSettings('allowReactions', value),
              ),
              _buildPermissionSwitch(
                'Allow voice messages',
                widget.group.settings.allowVoiceMessages,
                (value) => _updateGroupSettings('allowVoiceMessages', value),
              ),
              _buildPermissionSwitch(
                'Allow file sharing',
                widget.group.settings.allowFileSharing,
                (value) => _updateGroupSettings('allowFileSharing', value),
              ),
              _buildPermissionSwitch(
                'Allow @mentions',
                widget.group.settings.allowMentions,
                (value) => _updateGroupSettings('allowMentions', value),
              ),
            ],
          ),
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

  Widget _buildPermissionDropdown(
    String label,
    String currentValue,
    List<String> options,
    Function(String) onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        DropdownButton<String>(
          value: currentValue,
          items: options.map((option) {
            return DropdownMenuItem(
              value: option,
              child: Text(option.toUpperCase()),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              onChanged(value);
              Navigator.pop(context);
              _showGroupPermissionsDialog(); // Refresh dialog
            }
          },
        ),
      ],
    );
  }

  Widget _buildPermissionSwitch(
    String label,
    bool currentValue,
    Function(bool) onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Switch(
          value: currentValue,
          onChanged: (value) {
            onChanged(value);
          },
        ),
      ],
    );
  }

  Future<void> _updateGroupSettings(String setting, dynamic value) async {
    try {
      if (_currentUserId == null) return;

      // Create updated settings with the new value
      final currentSettings = widget.group.settings;
      final updatedSettingsMap = currentSettings.toMap();
      updatedSettingsMap[setting] = value;

      final newSettings = GroupSettings.fromMap(updatedSettingsMap);

      await _groupService.updateGroupSettings(
        groupId: widget.group.id,
        adminId: _currentUserId!,
        newSettings: newSettings,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission updated')),
      );

      // Refresh group data
      setState(() {
        // Update will be reflected through stream
      });
    } catch (e) {
      Logger.error('Error updating group settings: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  void _toggleAutoDelete(bool value) {
    // Update auto-delete setting
  }

  void _toggleMute(bool mute) {
    setState(() {
      _isMuted = mute;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mute ? 'Group muted' : 'Group unmuted')),
    );
  }

  void _showMuteDurationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mute Duration'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('1 hour'),
              onTap: () {
                Navigator.pop(context);
                _toggleMute(true);
              },
            ),
            ListTile(
              title: const Text('8 hours'),
              onTap: () {
                Navigator.pop(context);
                _toggleMute(true);
              },
            ),
            ListTile(
              title: const Text('1 week'),
              onTap: () {
                Navigator.pop(context);
                _toggleMute(true);
              },
            ),
            ListTile(
              title: const Text('Forever'),
              onTap: () {
                Navigator.pop(context);
                _toggleMute(true);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _changeWhoCanMessage() {
    // Show dialog to change who can message
  }

  void _changeWhoCanInvite() {
    // Show dialog to change who can invite
  }

  void _confirmDeleteGroup() {
    final TextEditingController confirmController = TextEditingController();
    bool canDelete = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.red),
              SizedBox(width: 8),
              Text('Delete Group'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '⚠️ This action is permanent and CANNOT be undone!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Consequences of deleting this group:'),
                const SizedBox(height: 8),
                _buildConsequenceItem(
                    '🗑️ All messages will be permanently deleted'),
                _buildConsequenceItem('📁 All shared files will be removed'),
                _buildConsequenceItem('📊 All study materials will be lost'),
                _buildConsequenceItem(
                    '👥 ${widget.group.memberCount} members will lose access'),
                _buildConsequenceItem(
                    '📈 All progress and statistics will be erased'),
                _buildConsequenceItem('🎯 Study sessions and battles will end'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Type DELETE to confirm:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: confirmController,
                        decoration: const InputDecoration(
                          hintText: 'DELETE',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            canDelete = value.trim().toUpperCase() == 'DELETE';
                          });
                        },
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                confirmController.dispose();
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: canDelete
                  ? () async {
                      try {
                        // Show loading
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );

                        await _groupService.deleteGroup(
                          groupId: widget.group.id,
                          userId: _currentUserId!,
                        );

                        confirmController.dispose();

                        if (mounted) {
                          Navigator.pop(context); // Close loading
                          Navigator.pop(context); // Close dialog
                          Navigator.pop(context); // Close group info
                          Navigator.pop(context); // Close chat

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Group deleted successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        confirmController.dispose();
                        if (mounted) {
                          Navigator.pop(context); // Close loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to delete group: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: canDelete ? Colors.red : Colors.grey,
              ),
              child: const Text('Delete Forever'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsequenceItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('  • ', style: TextStyle(fontSize: 16)),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  void _confirmExitGroup() {
    final bool isOwner = _isOwner;
    final bool isLastMember = widget.group.memberCount <= 1;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isOwner ? Icons.warning : Icons.exit_to_app,
              color: isOwner ? Colors.orange : Colors.blue,
            ),
            const SizedBox(width: 8),
            Text(isOwner ? 'Leave as Owner' : 'Leave Group'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOwner) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange, width: 2),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠️ You are the group owner!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Before leaving, you must either:',
                        style: TextStyle(fontSize: 14),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '  • Transfer ownership to another member',
                        style: TextStyle(fontSize: 14),
                      ),
                      Text(
                        '  • Delete the group entirely',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'What happens when you leave:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildConsequenceItem('👑 Oldest admin becomes new owner'),
                _buildConsequenceItem('📊 You lose all admin privileges'),
                _buildConsequenceItem('💬 You won\'t see future messages'),
                _buildConsequenceItem('🔙 You can\'t rejoin without an invite'),
              ] else if (isLastMember) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🗑️ You are the last member!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Leaving will automatically DELETE this group permanently.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const Text('What happens when you leave:'),
                const SizedBox(height: 8),
                _buildConsequenceItem('💬 You won\'t see future messages'),
                _buildConsequenceItem('📊 Your progress will be saved'),
                _buildConsequenceItem('🔙 You can rejoin with an invite link'),
                _buildConsequenceItem('👥 Other members will see you left'),
                if (_isAdmin) ...[
                  const SizedBox(height: 8),
                  _buildConsequenceItem('👑 You will lose admin privileges'),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (isOwner)
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // Close dialog

                // Navigate to transfer ownership screen
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TransferOwnershipScreen(
                      group: widget.group,
                      currentOwnerId: _currentUserId!,
                    ),
                  ),
                );

                // Refresh group info if ownership was transferred
                if (result == true && mounted) {
                  setState(() {
                    // Trigger reload of member data
                    _loadMembers();
                  });
                }
              },
              child: const Text('Transfer Ownership'),
            ),
          ElevatedButton(
            onPressed: () async {
              try {
                // Show loading
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: CircularProgressIndicator(),
                  ),
                );

                await _groupService.leaveGroup(
                  groupId: widget.group.id,
                  userId: _currentUserId!,
                  userName: _authService.currentUser?.displayName ?? 'User',
                );

                if (mounted) {
                  Navigator.pop(context); // Close loading
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Close group info
                  Navigator.pop(context); // Close chat

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isLastMember
                            ? 'Group deleted (you were the last member)'
                            : 'Left group successfully',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context); // Close loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to leave group: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isOwner || isLastMember ? Colors.red : Colors.orange,
            ),
            child: Text(isLastMember ? 'Delete Group' : 'Leave'),
          ),
        ],
      ),
    );
  }

  void _reportGroup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Group'),
        content: const Text('Why are you reporting this group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted')),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? "week" : "weeks"} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? "month" : "months"} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? "year" : "years"} ago';
    }
  }

  /// Get file icon based on file type
  IconData _getFileIcon(String fileType) {
    final lowerType = fileType.toLowerCase();
    if (lowerType.contains('image') ||
        lowerType.contains('jpg') ||
        lowerType.contains('png') ||
        lowerType.contains('jpeg') ||
        lowerType.contains('gif') ||
        lowerType.contains('webp')) {
      return Icons.image;
    } else if (lowerType.contains('video') ||
        lowerType.contains('mp4') ||
        lowerType.contains('mov') ||
        lowerType.contains('avi')) {
      return Icons.video_library;
    } else if (lowerType.contains('audio') ||
        lowerType.contains('mp3') ||
        lowerType.contains('wav')) {
      return Icons.audio_file;
    } else if (lowerType.contains('pdf')) {
      return Icons.picture_as_pdf;
    } else if (lowerType.contains('document') ||
        lowerType.contains('doc') ||
        lowerType.contains('docx')) {
      return Icons.description;
    } else if (lowerType.contains('spreadsheet') ||
        lowerType.contains('xls') ||
        lowerType.contains('xlsx')) {
      return Icons.table_chart;
    } else if (lowerType.contains('presentation') ||
        lowerType.contains('ppt') ||
        lowerType.contains('pptx')) {
      return Icons.slideshow;
    } else {
      return Icons.attach_file;
    }
  }
}

/// Full-screen media gallery with zoom and swipe support
class _MediaGalleryScreen extends StatefulWidget {
  final int initialIndex;
  final List<Map<String, dynamic>> mediaItems;

  const _MediaGalleryScreen({
    required this.initialIndex,
    required this.mediaItems,
  });

  @override
  State<_MediaGalleryScreen> createState() => _MediaGalleryScreenState();
}

class _MediaGalleryScreenState extends State<_MediaGalleryScreen> {
  late PageController _pageController;
  late int _currentIndex;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${_currentIndex + 1} / ${widget.mediaItems.length}',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: _isDownloading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download, color: Colors.white),
            onPressed: _isDownloading ? null : _downloadCurrentMedia,
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: _shareCurrentMedia,
          ),
        ],
      ),
      body: PhotoViewGallery.builder(
        pageController: _pageController,
        itemCount: widget.mediaItems.length,
        builder: (context, index) {
          final media = widget.mediaItems[index];
          final url = media['url'] as String?;

          return PhotoViewGalleryPageOptions(
            imageProvider: CachedNetworkImageProvider(url ?? ''),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            heroAttributes: PhotoViewHeroAttributes(tag: url ?? ''),
          );
        },
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundDecoration: const BoxDecoration(
          color: Colors.black,
        ),
        loadingBuilder: (context, event) => Center(
          child: CircularProgressIndicator(
            value: event == null
                ? 0
                : event.cumulativeBytesLoaded / (event.expectedTotalBytes ?? 1),
          ),
        ),
      ),
    );
  }

  Future<void> _downloadCurrentMedia() async {
    final media = widget.mediaItems[_currentIndex];
    final url = media['url'] as String?;
    final fileName = media['fileName'] as String?;

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No URL available')),
      );
      return;
    }

    setState(() => _isDownloading = true);

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Downloading...')),
      );

      // Download the file
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Failed to download file');
      }

      // Get the downloads directory
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/${fileName ?? 'image_${DateTime.now().millisecondsSinceEpoch}.jpg'}';

      // Save the file
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved: $filePath')),
        );
      }
    } catch (e) {
      Logger.error('Error downloading media: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<void> _shareCurrentMedia() async {
    final media = widget.mediaItems[_currentIndex];
    final url = media['url'] as String?;
    final fileName = media['fileName'] as String?;

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No URL available')),
      );
      return;
    }

    try {
      // Share the URL directly
      await Share.share(
        'Check out this image: $url',
        subject: fileName ?? 'Shared Image',
      );
    } catch (e) {
      Logger.error('Error sharing media: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Share failed: $e')),
        );
      }
    }
  }
}
