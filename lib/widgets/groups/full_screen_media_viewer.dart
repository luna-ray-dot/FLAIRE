import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../models/groups/group_message.dart';

/// Full Screen Media Viewer - WhatsApp Parity Feature
///
/// Professional gallery with:
/// - Swipe between media
/// - Pinch to zoom
/// - Double tap zoom
/// - Share/Download/Forward actions
/// - Caption display
/// - Sender info
/// - Page indicators
class FullScreenMediaViewer extends StatefulWidget {
  final List<MediaItem> mediaItems;
  final int initialIndex;
  final VoidCallback? onDelete;
  final Function(MediaItem)? onForward;
  final Function(MediaItem)? onStar;
  final Set<String>? starredMediaIds;

  const FullScreenMediaViewer({
    super.key,
    required this.mediaItems,
    this.initialIndex = 0,
    this.onDelete,
    this.onForward,
    this.onStar,
    this.starredMediaIds,
  });

  @override
  State<FullScreenMediaViewer> createState() => _FullScreenMediaViewerState();
}

class _FullScreenMediaViewerState extends State<FullScreenMediaViewer>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late int _currentIndex;
  late AnimationController _uiAnimationController;
  late Animation<double> _uiOpacityAnimation;
  bool _showUI = true;
  bool _isDownloading = false;
  Timer? _hideUITimer;
  late Set<String> _localStarredIds;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _localStarredIds = Set<String>.from(widget.starredMediaIds ?? {});

    _uiAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _uiOpacityAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _uiAnimationController, curve: Curves.easeInOut),
    );
    _uiAnimationController.forward();

    // Hide system UI for immersive experience
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Auto-hide UI after 3 seconds
    _startHideUITimer();
  }

  void _startHideUITimer() {
    _hideUITimer?.cancel();
    _hideUITimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _showUI) {
        _toggleUI();
      }
    });
  }

  void _toggleUI() {
    setState(() => _showUI = !_showUI);
    if (_showUI) {
      _uiAnimationController.forward();
      _startHideUITimer();
    } else {
      _uiAnimationController.reverse();
    }
  }

  @override
  void dispose() {
    _hideUITimer?.cancel();
    _pageController.dispose();
    _uiAnimationController.dispose();
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  MediaItem get _currentMedia => widget.mediaItems[_currentIndex];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleUI,
        child: Stack(
          children: [
            // Main gallery
            _buildGallery(),

            // Top bar with sender info
            AnimatedBuilder(
              animation: _uiOpacityAnimation,
              builder: (context, child) {
                return Opacity(
                  opacity: _uiOpacityAnimation.value,
                  child: _buildTopBar(),
                );
              },
            ),

            // Bottom bar with actions
            AnimatedBuilder(
              animation: _uiOpacityAnimation,
              builder: (context, child) {
                return Opacity(
                  opacity: _uiOpacityAnimation.value,
                  child: _buildBottomBar(),
                );
              },
            ),

            // Page indicators (if multiple images)
            if (widget.mediaItems.length > 1)
              AnimatedBuilder(
                animation: _uiOpacityAnimation,
                builder: (context, child) {
                  return Opacity(
                    opacity: _uiOpacityAnimation.value,
                    child: _buildPageIndicators(),
                  );
                },
              ),

            // Download progress overlay
            if (_isDownloading) _buildDownloadOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildGallery() {
    return PhotoViewGallery.builder(
      scrollPhysics: const BouncingScrollPhysics(),
      builder: (context, index) {
        final media = widget.mediaItems[index];
        return PhotoViewGalleryPageOptions(
          imageProvider: CachedNetworkImageProvider(media.url),
          initialScale: PhotoViewComputedScale.contained,
          minScale: PhotoViewComputedScale.contained * 0.8,
          maxScale: PhotoViewComputedScale.covered * 4,
          heroAttributes: PhotoViewHeroAttributes(tag: media.id),
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image, size: 64, color: Colors.white54),
                  SizedBox(height: 16),
                  Text(
                    'Failed to load image',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            );
          },
        );
      },
      itemCount: widget.mediaItems.length,
      loadingBuilder: (context, event) => Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            value: event == null
                ? null
                : event.cumulativeBytesLoaded / (event.expectedTotalBytes ?? 1),
            strokeWidth: 2,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
      backgroundDecoration: const BoxDecoration(color: Colors.black),
      pageController: _pageController,
      onPageChanged: (index) {
        setState(() => _currentIndex = index);
        _startHideUITimer();
      },
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              bottom: 16,
              left: 8,
              right: 16,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.7),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              children: [
                // Back button
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),

                // Sender avatar
                if (_currentMedia.senderAvatar != null)
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: CachedNetworkImageProvider(
                      _currentMedia.senderAvatar!,
                    ),
                  )
                else
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      _currentMedia.senderName.isNotEmpty
                          ? _currentMedia.senderName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                const SizedBox(width: 12),

                // Sender info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currentMedia.senderName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatTimestamp(_currentMedia.timestamp),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Page counter
                if (widget.mediaItems.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_currentIndex + 1}/${widget.mediaItems.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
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

  Widget _buildBottomBar() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom + 16,
              top: 16,
              left: 16,
              right: 16,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.7),
                  Colors.transparent,
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Caption (if exists)
                if (_currentMedia.caption != null &&
                    _currentMedia.caption!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _currentMedia.caption!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                // Action buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: Icons.share,
                      label: 'Share',
                      onTap: _shareMedia,
                    ),
                    _buildActionButton(
                      icon: Icons.forward,
                      label: 'Forward',
                      onTap: widget.onForward != null
                          ? () => widget.onForward!(_currentMedia)
                          : null,
                    ),
                    _buildActionButton(
                      icon: Icons.download,
                      label: 'Save',
                      onTap: _downloadMedia,
                    ),
                    _buildActionButton(
                      icon: _isMediaStarred(_currentMedia.id)
                          ? Icons.star
                          : Icons.star_outline,
                      label:
                          _isMediaStarred(_currentMedia.id) ? 'Unstar' : 'Star',
                      onTap: _starMedia,
                      color: _isMediaStarred(_currentMedia.id)
                          ? Colors.amber
                          : null,
                    ),
                    if (widget.onDelete != null)
                      _buildActionButton(
                        icon: Icons.delete_outline,
                        label: 'Delete',
                        onTap: _deleteMedia,
                        color: Colors.red.shade300,
                      ),
                  ],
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
    VoidCallback? onTap,
    Color? color,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: onTap != null ? (color ?? Colors.white) : Colors.white38,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: onTap != null ? (color ?? Colors.white) : Colors.white38,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageIndicators() {
    return Positioned(
      bottom: MediaQuery.of(context).padding.bottom + 120,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          widget.mediaItems.length,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: _currentIndex == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: _currentIndex == index
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(height: 16),
            Text(
              'Saving...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inDays == 0) {
      return 'Today at ${_formatTime(timestamp)}';
    } else if (diff.inDays == 1) {
      return 'Yesterday at ${_formatTime(timestamp)}';
    } else if (diff.inDays < 7) {
      final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${weekdays[timestamp.weekday - 1]} at ${_formatTime(timestamp)}';
    } else {
      return '${timestamp.month}/${timestamp.day}/${timestamp.year}';
    }
  }

  String _formatTime(DateTime timestamp) {
    final hour = timestamp.hour > 12 ? timestamp.hour - 12 : timestamp.hour;
    final period = timestamp.hour >= 12 ? 'PM' : 'AM';
    return '$hour:${timestamp.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _shareMedia() async {
    try {
      await Share.share(
        '${_currentMedia.caption ?? ''}\n${_currentMedia.url}',
        subject: 'Shared media from FLAIRE',
      );
    } catch (e) {
      _showSnackBar('Failed to share: $e');
    }
  }

  Future<void> _downloadMedia() async {
    setState(() => _isDownloading = true);

    try {
      // Download the image
      final response = await http.get(Uri.parse(_currentMedia.url));

      // Get downloads directory
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'FLAIRE_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = '${directory.path}/$fileName';

      // Save file
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      if (mounted) {
        _showSnackBar('Saved to $fileName');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Failed to save: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  void _starMedia() {
    final currentMedia = widget.mediaItems[_currentIndex];
    final isCurrentlyStarred = _localStarredIds.contains(currentMedia.id);

    // Toggle local state for immediate UI feedback
    setState(() {
      if (isCurrentlyStarred) {
        _localStarredIds.remove(currentMedia.id);
      } else {
        _localStarredIds.add(currentMedia.id);
      }
    });

    // Haptic feedback
    HapticFeedback.lightImpact();

    // Call the callback to persist to backend
    widget.onStar?.call(currentMedia);

    // Show snackbar
    _showSnackBar(
      isCurrentlyStarred ? 'Removed from starred' : 'Added to starred ⭐',
    );
  }

  bool _isMediaStarred(String mediaId) {
    return _localStarredIds.contains(mediaId);
  }

  void _deleteMedia() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Media'),
        content: const Text('Are you sure you want to delete this media?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onDelete?.call();
              if (widget.mediaItems.length == 1) {
                Navigator.pop(this.context);
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

/// Media item model for the viewer
class MediaItem {
  final String id;
  final String url;
  final String? thumbnailUrl;
  final MediaType type;
  final String senderName;
  final String? senderAvatar;
  final DateTime timestamp;
  final String? caption;
  final int? width;
  final int? height;
  final int? size;
  final String? fileName;
  final int? fileSize;
  final Duration? duration;
  final String? messageId;

  MediaItem({
    required this.id,
    required this.url,
    this.thumbnailUrl,
    required this.type,
    required this.senderName,
    this.senderAvatar,
    required this.timestamp,
    this.caption,
    this.width,
    this.height,
    this.size,
    this.fileName,
    this.fileSize,
    this.duration,
    this.messageId,
  });

  /// Create from GroupMessage media
  factory MediaItem.fromMessageMedia({
    required String id,
    required MessageMedia media,
    required String senderName,
    String? senderAvatar,
    required DateTime timestamp,
    String? caption,
    String? messageId,
  }) {
    return MediaItem(
      id: id,
      url: media.url,
      thumbnailUrl: media.thumbnail,
      type: _getMediaType(media.type),
      senderName: senderName,
      senderAvatar: senderAvatar,
      timestamp: timestamp,
      caption: caption,
      width: media.width,
      height: media.height,
      size: media.size,
      messageId: messageId,
    );
  }

  static MediaType _getMediaType(String type) {
    switch (type.toLowerCase()) {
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

  bool get isImage => type == MediaType.image;
  bool get isVideo => type == MediaType.video;
}

enum MediaType {
  image,
  video,
  audio,
  document,
}

/// Helper to open media viewer
void openMediaViewer({
  required BuildContext context,
  required List<MediaItem> mediaItems,
  int initialIndex = 0,
  VoidCallback? onDelete,
  Function(MediaItem)? onForward,
  Function(MediaItem)? onStar,
  Set<String>? starredMediaIds,
}) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      pageBuilder: (context, animation, secondaryAnimation) {
        return FadeTransition(
          opacity: animation,
          child: FullScreenMediaViewer(
            mediaItems: mediaItems,
            initialIndex: initialIndex,
            onDelete: onDelete,
            onForward: onForward,
            onStar: onStar,
            starredMediaIds: starredMediaIds,
          ),
        );
      },
    ),
  );
}
