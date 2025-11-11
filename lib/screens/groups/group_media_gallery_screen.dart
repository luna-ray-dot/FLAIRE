import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/group.dart';
import '../../models/group_media.dart';
import '../../services/group_media_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/groups/media_grid_item.dart';
import '../../config/responsive_typography.dart';

/// Screen displaying all media shared in a group
class GroupMediaGalleryScreen extends StatefulWidget {
  final Group group;

  const GroupMediaGalleryScreen({
    super.key,
    required this.group,
  });

  @override
  State<GroupMediaGalleryScreen> createState() =>
      _GroupMediaGalleryScreenState();
}

class _GroupMediaGalleryScreenState extends State<GroupMediaGalleryScreen>
    with SingleTickerProviderStateMixin {
  final GroupMediaService _mediaService = GroupMediaService();
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Media Gallery',
              style: ResponsiveTypography.headline3(context),
            ),
            Text(
              widget.group.name,
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Column(
            children: [
              // Search bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search media...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),

              // Filter tabs
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Images'),
                  Tab(text: 'Videos'),
                  Tab(text: 'Files'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMediaGrid(null), // All
          _buildMediaGrid(MediaType.image), // Images
          _buildMediaGrid(MediaType.video), // Videos
          _buildMediaGrid(MediaType.file), // Files
        ],
      ),
    );
  }

  Widget _buildMediaGrid(MediaType? filterType) {
    return StreamBuilder<List<GroupMedia>>(
      stream: _mediaService.streamGroupMedia(
        groupId: widget.group.id,
        filterByType: filterType,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error loading media',
                  style: ResponsiveTypography.body1(context),
                ),
                const SizedBox(height: 8),
                Text(
                  snapshot.error.toString(),
                  style: ResponsiveTypography.caption1(context),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        var mediaList = snapshot.data ?? [];

        // Apply search filter
        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase();
          mediaList = mediaList.where((media) {
            return media.senderName.toLowerCase().contains(query) ||
                (media.fileName?.toLowerCase().contains(query) ?? false);
          }).toList();
        }

        if (mediaList.isEmpty) {
          return _buildEmptyState(filterType);
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: mediaList.length,
          itemBuilder: (context, index) {
            final media = mediaList[index];
            return MediaGridItem(
              media: media,
              showSenderInfo: true,
              onTap: () => _viewMedia(media),
              onLongPress: () => _showMediaOptions(media),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(MediaType? filterType) {
    String message;
    IconData icon;

    if (_searchQuery.isNotEmpty) {
      message = 'No media found matching "$_searchQuery"';
      icon = Icons.search_off;
    } else {
      switch (filterType) {
        case MediaType.image:
          message = 'No images shared yet';
          icon = Icons.image;
          break;
        case MediaType.video:
          message = 'No videos shared yet';
          icon = Icons.video_library;
          break;
        case MediaType.file:
          message = 'No files shared yet';
          icon = Icons.insert_drive_file;
          break;
        default:
          message = 'No media shared yet';
          icon = Icons.photo_library;
      }
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: ResponsiveTypography.body1(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _viewMedia(GroupMedia media) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              color: Colors.black87,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          media.displayName,
                          style: ResponsiveTypography.body1(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Shared by ${media.senderName}',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        if (media.fileSize != null)
                          Text(
                            media.formattedFileSize,
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Media content
            Flexible(
              child: InteractiveViewer(
                child: Center(
                  child: _buildFullScreenMedia(media),
                ),
              ),
            ),

            // Actions
            Container(
              color: Colors.black87,
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.download,
                    label: 'Download',
                    onTap: () => _downloadMedia(media),
                  ),
                  _buildActionButton(
                    icon: Icons.share,
                    label: 'Share',
                    onTap: () => _shareMedia(media),
                  ),
                  _buildActionButton(
                    icon: Icons.open_in_browser,
                    label: 'Open',
                    onTap: () => _openMedia(media),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenMedia(GroupMedia media) {
    if (media.isImage) {
      return Image.network(
        media.url,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.broken_image,
            size: 100,
            color: Colors.white54,
          );
        },
      );
    } else if (media.isVideo) {
      // For videos, show a play button that opens in browser
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.play_circle_outline,
            size: 100,
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            'Tap "Open" to play video',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white,
            ),
          ),
        ],
      );
    } else {
      // For files, show file info
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.insert_drive_file,
            size: 100,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            media.displayName,
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          if (media.fileExtension != null)
            Text(
              media.fileExtension!,
              style: ResponsiveTypography.headline3(context).copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      );
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 4),
          Text(
            label,
            style: ResponsiveTypography.caption1(context).copyWith(
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showMediaOptions(GroupMedia media) {
    final user = context.read<AuthProvider>().user;
    final isAdmin = widget.group.admins.contains(user?.id);
    final isOwner = media.senderId == user?.id;

    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Download'),
            onTap: () {
              Navigator.pop(context);
              _downloadMedia(media);
            },
          ),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share'),
            onTap: () {
              Navigator.pop(context);
              _shareMedia(media);
            },
          ),
          ListTile(
            leading: const Icon(Icons.open_in_browser),
            title: const Text('Open in Browser'),
            onTap: () {
              Navigator.pop(context);
              _openMedia(media);
            },
          ),
          if (isAdmin || isOwner)
            ListTile(
              leading: Icon(Icons.delete,
                  color: Theme.of(context).colorScheme.error),
              title: Text(
                'Delete',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(media);
              },
            ),
        ],
      ),
    );
  }

  void _downloadMedia(GroupMedia media) {
    // In a real app, you would implement actual download functionality
    // For now, just show a message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading ${media.displayName}...'),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () => _openMedia(media),
        ),
      ),
    );
  }

  void _shareMedia(GroupMedia media) {
    // In a real app, you would use share_plus package
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sharing ${media.displayName}...'),
      ),
    );
  }

  Future<void> _openMedia(GroupMedia media) async {
    final uri = Uri.parse(media.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open media')),
        );
      }
    }
  }

  void _confirmDelete(GroupMedia media) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Media'),
        content:
            Text('Are you sure you want to delete "${media.displayName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMedia(media);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMedia(GroupMedia media) async {
    try {
      await _mediaService.deleteMedia(
        groupId: widget.group.id,
        messageId: media.messageId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Media deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting media: $e')),
        );
      }
    }
  }
}
