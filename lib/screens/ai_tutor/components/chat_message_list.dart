import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/chat_message.dart';
import '../../../models/groups/group_message.dart'; // MessageType enum
import '../../../theme/app_theme.dart';
import '../../../widgets/ai_tutor/glassmorphic_image_generation_loader.dart';
import '../../../widgets/groups/link_preview_widget.dart'; // YouTubeLinkPreview
import '../../../helpers/static_maps_helper.dart';
import '../../../config/environment_config.dart';

/// 🏗️ ChatMessageList Component
///
/// Renders the scrollable list of chat messages with:
/// - User and AI message bubbles
/// - Images, YouTube videos, web search results
/// - LaTeX and code rendering
/// - Message actions (copy, edit, favorite, reactions, etc.)
/// - Image generation loader
///
/// Extracted from unified_ai_chat_screen.dart to improve maintainability
class ChatMessageList extends StatelessWidget {
  final List<ChatMessage> messages;
  final ScrollController scrollController;
  final bool isGeneratingMedia;
  final String currentImagePrompt;
  final String? activeImageGenerationTaskId;
  final String? currentStreamingMessageId;

  // Callbacks for actions
  final VoidCallback onCancelImageGeneration;
  final Function(String imagePath) onDownloadImage;
  final Function(ChatMessage message) onToggleFavorite;
  final Function(ChatMessage message) onShowReactionPicker;
  final Function(ChatMessage message) onEditUserMessage;
  final Function(ChatMessage message) onResendMessage;
  final Function(String content) onReadAloud;
  final Function(String messageId) onRegenerateResponse;
  final Function(ChatMessage message) onBranchFromMessage;
  final Function(String messageId, bool isPositive) onSendFeedback;
  final Function(String content) onCopyMessage;
  final Function(ChatMessage message) onShowImageEditDialog;
  final Function(String youtubeUrl,
      {String? title,
      String? channelTitle,
      String? thumbnailUrl}) onLaunchYouTubeURL;
  final Function(String url, {String? title}) onOpenSourceReader;
  final Widget Function(String content) buildMessageContent;
  final String Function(DateTime timestamp) formatTime;
  final bool isSpeaking;

  const ChatMessageList({
    super.key,
    required this.messages,
    required this.scrollController,
    required this.isGeneratingMedia,
    required this.currentImagePrompt,
    required this.activeImageGenerationTaskId,
    required this.currentStreamingMessageId,
    required this.onCancelImageGeneration,
    required this.onDownloadImage,
    required this.onToggleFavorite,
    required this.onShowReactionPicker,
    required this.onEditUserMessage,
    required this.onResendMessage,
    required this.onReadAloud,
    required this.onRegenerateResponse,
    required this.onBranchFromMessage,
    required this.onSendFeedback,
    required this.onCopyMessage,
    required this.onShowImageEditDialog,
    required this.onLaunchYouTubeURL,
    required this.onOpenSourceReader,
    required this.buildMessageContent,
    required this.formatTime,
    required this.isSpeaking,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      itemCount: messages.length + (isGeneratingMedia ? 1 : 0),
      itemBuilder: (context, index) {
        // Show glassmorphic loader at the end if generating
        if (isGeneratingMedia && index == messages.length) {
          return GlasmorphicImageGenerationLoader(
            prompt: currentImagePrompt.isEmpty
                ? 'Generating image...'
                : currentImagePrompt,
            taskId: activeImageGenerationTaskId,
            onCancel: onCancelImageGeneration,
          );
        }

        final message = messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  /// Build individual message bubble
  Widget _buildMessageBubble(ChatMessage message) {
    final bool isUser = message.sender == MessageSender.user;
    final bool isStreaming = message.id == currentStreamingMessageId;

    // Check if this is a web search loading message
    final bool isSearching = message.content.contains('🔍 Searching the web') ||
        message.content.contains('🔍 Searching YouTube');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: isStreaming
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: Colors.white,
                    ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: isUser
                    ? AppTheme.primaryGradient
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.15),
                          Colors.white.withValues(alpha: 0.08),
                        ],
                      ),
                borderRadius: BorderRadius.circular(18).copyWith(
                  bottomLeft: isUser
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image display
                  if (message.type == MessageType.image) ...[
                    _buildImageContent(message),
                    const SizedBox(height: 8),
                  ],
                  // YouTube video preview
                  if (message.type == MessageType.youtube &&
                      message.youtubeVideoUrl != null) ...[
                    Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: YouTubeLinkPreview(
                        url: message.youtubeVideoUrl!,
                        title: message.youtubeVideoTitle,
                        channelName: message.youtubeChannelTitle,
                        thumbnailUrl: message.youtubeThumbnailUrl,
                        onTap: () => onLaunchYouTubeURL(
                          message.youtubeVideoUrl!,
                          title: message.youtubeVideoTitle,
                          channelTitle: message.youtubeChannelTitle,
                          thumbnailUrl: message.youtubeThumbnailUrl,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  // Web search animation indicator
                  if (isSearching) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildWebSearchAnimation(),
                          const SizedBox(width: 8),
                          Text(
                            'Searching...',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Message text with LaTeX support
                  buildMessageContent(message.content),
                  const SizedBox(height: 6),
                  // Timestamp and actions
                  _buildMessageActions(message, isUser),
                  // Display reactions
                  if (message.reactions != null &&
                      message.reactions!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildReactions(message.reactions!),
                  ],
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue, Colors.blueAccent],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, size: 16, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  /// Build image content with network/local/maps support
  Widget _buildImageContent(ChatMessage message) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(
          maxHeight: 250,
          maxWidth: double.infinity,
        ),
        child: Builder(
          builder: (ctx) {
            // ✅ FIX: Check cloud URL first (uploadedImageUrl) for persistence
            if (message.uploadedImageUrl != null &&
                message.uploadedImageUrl!.isNotEmpty) {
              return GestureDetector(
                onLongPress: () => onShowImageEditDialog(message),
                child: Image.network(
                  message.uploadedImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    // Fallback to local path if cloud URL fails
                    if (message.imagePath != null) {
                      final file = File(message.imagePath!);
                      if (file.existsSync()) {
                        return Image.file(file, fit: BoxFit.cover);
                      }
                    }
                    return _imageErrorPlaceholder();
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                ),
              );
            }

            // If imagePath is provided and is a URL, use network image
            if (message.imagePath != null &&
                message.imagePath!.startsWith('http')) {
              final url = message.imagePath!;
              return GestureDetector(
                onTap: () async {
                  // If it's a maps link or a google static maps URL, open in external maps
                  if (await canLaunchUrl(Uri.parse(url))) {
                    await launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _imageErrorPlaceholder();
                  },
                ),
              );
            }

            // If imagePath is a local file path
            if (message.imagePath != null) {
              final file = File(message.imagePath!);
              if (file.existsSync()) {
                return GestureDetector(
                  onLongPress: () => onShowImageEditDialog(message),
                  child: Image.file(
                    file,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _imageErrorPlaceholder();
                    },
                  ),
                );
              }
            }

            // If no imagePath but content contains coordinates, generate static map URL
            final coordMatch = RegExp(
              r"([-+]?[0-9]*\.?[0-9]+)\s*,\s*([-+]?[0-9]*\.?[0-9]+)",
            );
            final match = coordMatch.firstMatch(message.content);
            if (match != null &&
                EnvironmentConfig.googleMapsApiKey.isNotEmpty) {
              final lat = double.tryParse(match.group(1)!);
              final lng = double.tryParse(match.group(2)!);
              if (lat != null && lng != null) {
                final mapUrl = StaticMapsHelper().generateStaticMapUrl(
                  latitude: lat,
                  longitude: lng,
                  zoom: 14,
                  width: 800,
                  height: 400,
                );
                if (mapUrl.isNotEmpty) {
                  return GestureDetector(
                    onTap: () async {
                      final mapsUrl =
                          'https://www.google.com/maps/search/?api=1&query=${lat},${lng}';
                      if (await canLaunchUrl(Uri.parse(mapsUrl))) {
                        await launchUrl(
                          Uri.parse(mapsUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    child: Image.network(
                      mapUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _imageErrorPlaceholder();
                      },
                    ),
                  );
                }
              }
            }

            // Default placeholder when no image found
            return _imageErrorPlaceholder();
          },
        ),
      ),
    );
  }

  /// Build message action buttons (copy, favorite, edit, etc.)
  Widget _buildMessageActions(ChatMessage message, bool isUser) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          formatTime(message.timestamp),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
        // Copy button - available for BOTH user and AI messages
        InkWell(
          onTap: () => onCopyMessage(message.content),
          child: Tooltip(
            message: 'Copy message',
            child: Icon(
              Icons.content_copy,
              size: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
        // Download button - for image messages
        if (message.type == MessageType.image && message.imagePath != null)
          InkWell(
            onTap: () => onDownloadImage(message.imagePath!),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.download_rounded,
                    size: 12,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        // Favorite button (both user and AI)
        InkWell(
          onTap: () => onToggleFavorite(message),
          child: Tooltip(
            message: message.isFavorite == true ? 'Unfavorite' : 'Favorite',
            child: Icon(
              message.isFavorite == true ? Icons.star : Icons.star_border,
              size: 14,
              color: message.isFavorite == true
                  ? Colors.amber
                  : Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
        // Reaction button (both user and AI)
        InkWell(
          onTap: () => onShowReactionPicker(message),
          child: Tooltip(
            message: 'Add reaction',
            child: Icon(
              Icons.add_reaction_outlined,
              size: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
        // User-only actions
        if (isUser) ...[
          // Edit button
          InkWell(
            onTap: () => onEditUserMessage(message),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.orange.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_outlined,
                    size: 12,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Resend button
          InkWell(
            onTap: () => onResendMessage(message),
            child: Tooltip(
              message: 'Resend message',
              child: Icon(
                Icons.refresh,
                size: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
        // AI-only actions
        if (!isUser) ...[
          InkWell(
            onTap: () => onReadAloud(message.content),
            child: Icon(
              isSpeaking ? Icons.stop : Icons.volume_up,
              size: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          InkWell(
            onTap: () => onRegenerateResponse(message.id),
            child: Icon(
              Icons.refresh,
              size: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          // Branch from here
          InkWell(
            onTap: () => onBranchFromMessage(message),
            child: Tooltip(
              message: 'Branch from here',
              child: Icon(
                Icons.call_split,
                size: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ),
          // Thumbs up
          InkWell(
            onTap: () => onSendFeedback(message.id, true),
            child: Icon(
              message.feedback == true
                  ? Icons.thumb_up
                  : Icons.thumb_up_outlined,
              size: 14,
              color: message.feedback == true
                  ? Colors.green
                  : Colors.white.withValues(alpha: 0.6),
            ),
          ),
          // Thumbs down
          InkWell(
            onTap: () => onSendFeedback(message.id, false),
            child: Icon(
              message.feedback == false
                  ? Icons.thumb_down
                  : Icons.thumb_down_outlined,
              size: 14,
              color: message.feedback == false
                  ? Colors.orange
                  : Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ],
    );
  }

  /// Build reactions display
  Widget _buildReactions(List<String> reactions) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: reactions.map((emoji) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 14),
          ),
        );
      }).toList(),
    );
  }

  /// Web search animation
  Widget _buildWebSearchAnimation() {
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(
          Colors.white.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  /// Image error placeholder
  Widget _imageErrorPlaceholder() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Image not available',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
