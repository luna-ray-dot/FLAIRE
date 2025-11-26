import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../widgets/groups/full_screen_media_viewer.dart';
import '../../utils/logger.dart';

/// WhatsApp-style media gallery for group chats
/// Shows all shared media organized by type with grid/list views
class GroupMediaGallery extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupMediaGallery({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupMediaGallery> createState() => _GroupMediaGalleryState();
}

class _GroupMediaGalleryState extends State<GroupMediaGallery>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isGridView = true;
  bool _isSelectionMode = false;
  final Set<String> _selectedItems = {};
  String _sortOrder = 'newest'; // newest, oldest, largest
  bool _isDeleting = false;
  bool _isSharing = false;

  // Cache media items for batch operations
  final Map<String, MediaItem> _mediaItemsCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _toggleSelectionMode() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(String itemId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedItems.contains(itemId)) {
        _selectedItems.remove(itemId);
        if (_selectedItems.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedItems.add(itemId);
      }
    });
  }

  void _deleteSelected() {
    HapticFeedback.heavyImpact();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text(
          'Delete Selected?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Delete ${_selectedItems.length} item(s)? This cannot be undone.',
          style: TextStyle(color: Colors.grey.shade400),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _performDeletion();
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _performDeletion() async {
    if (_selectedItems.isEmpty) return;

    setState(() => _isDeleting = true);

    try {
      // Get the items to delete from cache
      final itemsToDelete = _selectedItems
          .where((id) => _mediaItemsCache.containsKey(id))
          .map((id) => _mediaItemsCache[id]!)
          .toList();

      // Delete from Firebase Storage and Firestore
      for (final item in itemsToDelete) {
        try {
          // Delete from Firebase Storage using the URL
          if (item.url.contains('firebasestorage.googleapis.com') ||
              item.url.contains('storage.googleapis.com')) {
            final ref = FirebaseStorage.instance.refFromURL(item.url);
            await ref.delete();
          }

          // Delete message reference from Firestore if messageId is available
          if (item.messageId != null) {
            await FirebaseFirestore.instance
                .collection('groups')
                .doc(widget.groupId)
                .collection('messages')
                .doc(item.messageId)
                .delete();
          }
        } catch (e) {
          Logger.error('Failed to delete item ${item.id}: $e');
        }
      }

      // Remove from cache
      for (final id in _selectedItems) {
        _mediaItemsCache.remove(id);
      }

      setState(() {
        _selectedItems.clear();
        _isSelectionMode = false;
        _isDeleting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted ${itemsToDelete.length} item(s)'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _isDeleting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareSelected() async {
    if (_selectedItems.isEmpty) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSharing = true);

    try {
      // Get the items to share from cache
      final itemsToShare = _selectedItems
          .where((id) => _mediaItemsCache.containsKey(id))
          .map((id) => _mediaItemsCache[id]!)
          .toList();

      if (itemsToShare.isEmpty) {
        // No cached items, show placeholder message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select media items to share'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isSharing = false);
        return;
      }

      // Download files to temp directory for sharing
      final tempDir = await getTemporaryDirectory();
      final List<XFile> filesToShare = [];

      for (final item in itemsToShare) {
        try {
          // Download file
          final response = await http.get(Uri.parse(item.url));
          if (response.statusCode == 200) {
            final fileName = item.fileName ?? 'media_${item.id}';
            final file = File('${tempDir.path}/$fileName');
            await file.writeAsBytes(response.bodyBytes);
            filesToShare.add(XFile(file.path));
          }
        } catch (e) {
          debugPrint('Failed to download ${item.url}: $e');
        }
      }

      if (filesToShare.isNotEmpty) {
        await Share.shareXFiles(
          filesToShare,
          text: 'Shared from FLAIRE',
        );
      }

      setState(() => _isSharing = false);
    } catch (e) {
      setState(() => _isSharing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.grey.shade900,
                  Colors.black,
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Custom app bar
                _buildAppBar(),

                // Tab bar
                _buildTabBar(),

                // Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _MediaTab(
                        groupId: widget.groupId,
                        type: MediaTabType.photos,
                        isGridView: _isGridView,
                        isSelectionMode: _isSelectionMode,
                        selectedItems: _selectedItems,
                        onItemTap: _handleItemTap,
                        onItemLongPress: _handleItemLongPress,
                        sortOrder: _sortOrder,
                      ),
                      _MediaTab(
                        groupId: widget.groupId,
                        type: MediaTabType.videos,
                        isGridView: _isGridView,
                        isSelectionMode: _isSelectionMode,
                        selectedItems: _selectedItems,
                        onItemTap: _handleItemTap,
                        onItemLongPress: _handleItemLongPress,
                        sortOrder: _sortOrder,
                      ),
                      _MediaTab(
                        groupId: widget.groupId,
                        type: MediaTabType.documents,
                        isGridView: _isGridView,
                        isSelectionMode: _isSelectionMode,
                        selectedItems: _selectedItems,
                        onItemTap: _handleItemTap,
                        onItemLongPress: _handleItemLongPress,
                        sortOrder: _sortOrder,
                      ),
                      _MediaTab(
                        groupId: widget.groupId,
                        type: MediaTabType.links,
                        isGridView: _isGridView,
                        isSelectionMode: _isSelectionMode,
                        selectedItems: _selectedItems,
                        onItemTap: _handleItemTap,
                        onItemLongPress: _handleItemLongPress,
                        sortOrder: _sortOrder,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Selection action bar
          if (_isSelectionMode) _buildSelectionBar(),

          // Loading overlay
          if (_isDeleting || _isSharing)
            Container(
              color: Colors.black.withValues(alpha: 0.7),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      _isDeleting ? 'Deleting...' : 'Preparing to share...',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handleItemTap(MediaItem item) {
    if (_isSelectionMode) {
      _toggleItemSelection(item.id);
    } else {
      // Open full screen viewer
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FullScreenMediaViewer(
            mediaItems: [item],
            initialIndex: 0,
          ),
        ),
      );
    }
  }

  void _handleItemLongPress(MediaItem item) {
    if (!_isSelectionMode) {
      _toggleSelectionMode();
    }
    _toggleItemSelection(item.id);
  }

  Widget _buildAppBar() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade800, width: 0.5),
            ),
          ),
          child: Row(
            children: [
              // Back button
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),

              // Title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSelectionMode
                          ? '${_selectedItems.length} selected'
                          : widget.groupName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!_isSelectionMode)
                      Text(
                        'Media, files, and links',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),

              // View toggle
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isGridView = !_isGridView);
                },
                icon: Icon(
                  _isGridView ? Icons.view_list : Icons.grid_view,
                  color: Colors.white,
                ),
              ),

              // Sort menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort, color: Colors.white),
                color: Colors.grey.shade900,
                onSelected: (value) {
                  setState(() => _sortOrder = value);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'newest',
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_downward,
                          color: _sortOrder == 'newest'
                              ? Colors.blue
                              : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Newest first',
                          style: TextStyle(
                            color: _sortOrder == 'newest'
                                ? Colors.blue
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'oldest',
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_upward,
                          color: _sortOrder == 'oldest'
                              ? Colors.blue
                              : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Oldest first',
                          style: TextStyle(
                            color: _sortOrder == 'oldest'
                                ? Colors.blue
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'largest',
                    child: Row(
                      children: [
                        Icon(
                          Icons.storage,
                          color: _sortOrder == 'largest'
                              ? Colors.blue
                              : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Largest first',
                          style: TextStyle(
                            color: _sortOrder == 'largest'
                                ? Colors.blue
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Selection mode toggle
              if (_isSelectionMode)
                IconButton(
                  onPressed: _toggleSelectionMode,
                  icon: const Icon(Icons.close, color: Colors.white),
                )
              else
                IconButton(
                  onPressed: _toggleSelectionMode,
                  icon: const Icon(Icons.checklist, color: Colors.white),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.blue,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        tabs: const [
          Tab(text: 'Photos'),
          Tab(text: 'Videos'),
          Tab(text: 'Files'),
          Tab(text: 'Links'),
        ],
      ),
    );
  }

  Widget _buildSelectionBar() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: BoxDecoration(
              color: Colors.grey.shade900.withValues(alpha: 0.9),
              border: Border(
                top: BorderSide(color: Colors.grey.shade800),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  icon: Icons.share,
                  label: 'Share',
                  onTap: _shareSelected,
                  enabled: _selectedItems.isNotEmpty,
                ),
                _buildActionButton(
                  icon: Icons.forward,
                  label: 'Forward',
                  onTap: () {},
                  enabled: _selectedItems.isNotEmpty,
                ),
                _buildActionButton(
                  icon: Icons.download,
                  label: 'Save',
                  onTap: () {},
                  enabled: _selectedItems.isNotEmpty,
                ),
                _buildActionButton(
                  icon: Icons.delete_outline,
                  label: 'Delete',
                  onTap: _deleteSelected,
                  enabled: _selectedItems.isNotEmpty,
                  isDestructive: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
    bool isDestructive = false,
  }) {
    final color = enabled
        ? (isDestructive ? Colors.red : Colors.white)
        : Colors.grey.shade600;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

enum MediaTabType { photos, videos, documents, links }

class _MediaTab extends StatelessWidget {
  final String groupId;
  final MediaTabType type;
  final bool isGridView;
  final bool isSelectionMode;
  final Set<String> selectedItems;
  final Function(MediaItem) onItemTap;
  final Function(MediaItem) onItemLongPress;
  final String sortOrder;

  const _MediaTab({
    required this.groupId,
    required this.type,
    required this.isGridView,
    required this.isSelectionMode,
    required this.selectedItems,
    required this.onItemTap,
    required this.onItemLongPress,
    required this.sortOrder,
  });

  String get _messageTypeFilter {
    switch (type) {
      case MediaTabType.photos:
        return 'image';
      case MediaTabType.videos:
        return 'video';
      case MediaTabType.documents:
        return 'file';
      case MediaTabType.links:
        return 'link';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Stream media messages from Firestore filtered by type
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .where('type', isEqualTo: _messageTypeFilter)
          .orderBy('timestamp', descending: sortOrder == 'newest')
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.red.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load media',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState();
        }

        // Convert documents to MediaItems
        final items = docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return MediaItem(
            id: doc.id,
            url: data['mediaUrl'] ?? data['content'] ?? '',
            thumbnailUrl: data['thumbnailUrl'],
            type: _getMediaType(data['type']),
            senderName: data['senderName'] ?? 'Unknown',
            senderAvatar: data['senderAvatar'],
            timestamp:
                (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
            caption: data['content'],
            messageId: doc.id,
          );
        }).toList();

        // Sort by size if needed
        if (sortOrder == 'largest') {
          items.sort((a, b) => (b.size ?? 0).compareTo(a.size ?? 0));
        }

        if (isGridView) {
          return _buildGridView(items);
        } else {
          return _buildListView(items);
        }
      },
    );
  }

  MediaType _getMediaType(String? type) {
    switch (type?.toLowerCase()) {
      case 'image':
        return MediaType.image;
      case 'video':
        return MediaType.video;
      case 'audio':
        return MediaType.audio;
      default:
        return MediaType.document;
    }
  }

  Widget _buildGridView(List<MediaItem> items) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = selectedItems.contains(item.id);

        return MediaGridItem(
          item: item,
          isSelected: isSelected,
          isSelectionMode: isSelectionMode,
          onTap: () => onItemTap(item),
          onLongPress: () => onItemLongPress(item),
        );
      },
    );
  }

  Widget _buildListView(List<MediaItem> items) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = selectedItems.contains(item.id);

        // Use appropriate list item widget based on type
        switch (type) {
          case MediaTabType.documents:
            return DocumentListItem(
              item: item,
              isSelected: isSelected,
              isSelectionMode: isSelectionMode,
              onTap: () => onItemTap(item),
              onLongPress: () => onItemLongPress(item),
            );
          case MediaTabType.links:
            return LinkListItem(
              url: item.url,
              title: item.caption,
              timestamp: item.timestamp,
              senderName: item.senderName,
              isSelected: isSelected,
              isSelectionMode: isSelectionMode,
              onTap: () => onItemTap(item),
              onLongPress: () => onItemLongPress(item),
            );
          default:
            // For photos/videos in list view, use grid item wrapped in a container
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SizedBox(
                height: 100,
                child: MediaGridItem(
                  item: item,
                  isSelected: isSelected,
                  isSelectionMode: isSelectionMode,
                  onTap: () => onItemTap(item),
                  onLongPress: () => onItemLongPress(item),
                ),
              ),
            );
        }
      },
    );
  }

  Widget _buildEmptyState() {
    IconData icon;
    String message;

    switch (type) {
      case MediaTabType.photos:
        icon = Icons.photo_library_outlined;
        message = 'No photos shared yet';
        break;
      case MediaTabType.videos:
        icon = Icons.video_library_outlined;
        message = 'No videos shared yet';
        break;
      case MediaTabType.documents:
        icon = Icons.folder_outlined;
        message = 'No files shared yet';
        break;
      case MediaTabType.links:
        icon = Icons.link_outlined;
        message = 'No links shared yet';
        break;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade800.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 48,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Media shared in this group will appear here',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid item for photos/videos
class MediaGridItem extends StatelessWidget {
  final MediaItem item;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const MediaGridItem({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Thumbnail
          Hero(
            tag: 'gallery_${item.id}',
            child: CachedNetworkImage(
              imageUrl: item.thumbnailUrl ?? item.url,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey.shade800,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey.shade800,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),

          // Video indicator
          if (item.type == MediaType.video)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_arrow,
                      color: Colors.white,
                      size: 14,
                    ),
                    if (item.duration != null) ...[
                      const SizedBox(width: 2),
                      Text(
                        _formatDuration(item.duration!),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Selection indicator
          if (isSelectionMode)
            Positioned(
              top: 8,
              right: 8,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.blue
                      : Colors.white.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.blue : Colors.white,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),

          // Selected overlay
          if (isSelected)
            Container(
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.3),
                border: Border.all(color: Colors.blue, width: 3),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '${duration.inHours}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

/// List item for documents
class DocumentListItem extends StatelessWidget {
  final MediaItem item;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const DocumentListItem({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withValues(alpha: 0.2)
              : Colors.grey.shade900,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade800,
          ),
        ),
        child: Row(
          children: [
            // Selection checkbox
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.blue : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              ),

            // File icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _getFileColor().withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getFileIcon(),
                color: _getFileColor(),
                size: 24,
              ),
            ),

            const SizedBox(width: 12),

            // File info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.fileName ?? 'Unknown file',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_formatFileSize(item.fileSize ?? 0)} • ${_formatDate(item.timestamp)}',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Download button
            if (!isSelectionMode)
              IconButton(
                onPressed: () {},
                icon: Icon(
                  Icons.download_outlined,
                  color: Colors.grey.shade400,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getFileIcon() {
    final extension = item.fileName?.split('.').last.toLowerCase() ?? '';
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'zip':
      case 'rar':
        return Icons.folder_zip;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getFileColor() {
    final extension = item.fileName?.split('.').last.toLowerCase() ?? '';
    switch (extension) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'xls':
      case 'xlsx':
        return Colors.green;
      case 'ppt':
      case 'pptx':
        return Colors.orange;
      case 'zip':
      case 'rar':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// List item for links
class LinkListItem extends StatelessWidget {
  final String url;
  final String? title;
  final String? description;
  final String? imageUrl;
  final DateTime timestamp;
  final String senderName;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const LinkListItem({
    super.key,
    required this.url,
    this.title,
    this.description,
    this.imageUrl,
    required this.timestamp,
    required this.senderName,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withValues(alpha: 0.2)
              : Colors.grey.shade900,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade800,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selection checkbox
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 12, top: 8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.blue : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              ),

            // Link preview image
            if (imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: imageUrl!,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 72,
                    height: 72,
                    color: Colors.grey.shade800,
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: 72,
                    height: 72,
                    color: Colors.grey.shade800,
                    child: const Icon(Icons.link, color: Colors.grey),
                  ),
                ),
              )
            else
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.link, color: Colors.grey, size: 32),
              ),

            const SizedBox(width: 12),

            // Link info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title ?? _extractDomain(url),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      description!,
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    _extractDomain(url),
                    style: TextStyle(
                      color: Colors.blue.shade300,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Shared by $senderName',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            // Open in browser
            if (!isSelectionMode)
              IconButton(
                onPressed: () {},
                icon: Icon(
                  Icons.open_in_new,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _extractDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceFirst('www.', '');
    } catch (_) {
      return url;
    }
  }
}
