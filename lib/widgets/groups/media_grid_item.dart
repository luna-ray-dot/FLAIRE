import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/group_media.dart';
import '../../config/responsive_typography.dart';

/// A grid item displaying a single media item
class MediaGridItem extends StatelessWidget {
  final GroupMedia media;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showSenderInfo;

  const MediaGridItem({
    super.key,
    required this.media,
    required this.onTap,
    this.onLongPress,
    this.showSenderInfo = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Media content
              _buildMediaContent(context),

              // Overlay for videos and files
              if (media.isVideo || media.isFile) _buildOverlay(context),

              // Sender info overlay (optional)
              if (showSenderInfo) _buildSenderInfo(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaContent(BuildContext context) {
    if (media.isImage) {
      return CachedNetworkImage(
        imageUrl: media.thumbnailUrl ?? media.url,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Theme.of(context).colorScheme.surface,
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Theme.of(context).colorScheme.errorContainer,
          child: Icon(
            Icons.broken_image,
            color: Theme.of(context).colorScheme.error,
            size: 40,
          ),
        ),
      );
    } else if (media.isVideo) {
      // Show video thumbnail or placeholder
      return CachedNetworkImage(
        imageUrl: media.thumbnailUrl ?? '',
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Theme.of(context).colorScheme.surface,
          child: const Icon(
            Icons.play_circle_outline,
            size: 50,
            color: Colors.white70,
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Theme.of(context).colorScheme.surface,
          child: const Icon(
            Icons.play_circle_outline,
            size: 50,
            color: Colors.white70,
          ),
        ),
      );
    } else {
      // File - show icon and extension
      return Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getFileIcon(),
              size: 40,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 8),
            if (media.fileExtension != null)
              Text(
                media.fileExtension!,
                style: ResponsiveTypography.caption1(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
          ],
        ),
      );
    }
  }

  Widget _buildOverlay(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.3),
            ],
          ),
        ),
        child: Align(
          alignment: Alignment.center,
          child: Icon(
            media.isVideo ? Icons.play_circle_outline : Icons.insert_drive_file,
            size: 40,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSenderInfo(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
        child: Row(
          children: [
            Expanded(
              child: Text(
                media.senderName,
                style: ResponsiveTypography.caption1(context).copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getFileIcon() {
    final ext = media.fileExtension?.toLowerCase();

    if (ext == null) return Icons.insert_drive_file;

    // Document types
    if (['pdf'].contains(ext)) return Icons.picture_as_pdf;
    if (['doc', 'docx'].contains(ext)) return Icons.description;
    if (['xls', 'xlsx'].contains(ext)) return Icons.table_chart;
    if (['ppt', 'pptx'].contains(ext)) return Icons.slideshow;

    // Text types
    if (['txt', 'md'].contains(ext)) return Icons.text_snippet;

    // Archive types
    if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) {
      return Icons.folder_zip;
    }

    // Audio types
    if (['mp3', 'wav', 'flac', 'aac', 'ogg'].contains(ext)) {
      return Icons.audio_file;
    }

    // Code types
    if (['dart', 'java', 'py', 'js', 'ts', 'html', 'css', 'json', 'xml']
        .contains(ext)) {
      return Icons.code;
    }

    return Icons.insert_drive_file;
  }
}
