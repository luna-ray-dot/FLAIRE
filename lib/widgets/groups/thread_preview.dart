import 'package:flutter/material.dart';
import '../../models/message_thread.dart';
import '../../config/responsive_typography.dart';

/// Widget to display a thread preview below a message
///
/// Shows:
/// - Reply count
/// - Last reply preview
/// - Participant avatars
/// - Tap to open full thread
class ThreadPreview extends StatelessWidget {
  final MessageThread thread;
  final VoidCallback onTap;

  const ThreadPreview({
    super.key,
    required this.thread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Reply icon
            Icon(
              Icons.reply_rounded,
              size: 16,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),

            // Thread info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reply count and participants
                  Row(
                    children: [
                      Text(
                        '${thread.replyCount} ${thread.replyCount == 1 ? 'reply' : 'replies'}',
                        style: ResponsiveTypography.label2(context).copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Participant avatars (max 3)
                      _buildParticipantAvatars(context),
                    ],
                  ),

                  // Last reply preview
                  if (thread.lastReplyContent != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${thread.lastReplySenderName}: ',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.8),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Expanded(
                          child: Text(
                            thread.lastReplyContent!,
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Time since last reply
                  const SizedBox(height: 2),
                  Text(
                    _formatTime(thread.lastReplyAt),
                    style: ResponsiveTypography.caption2(context).copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),

            // Arrow indicator
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantAvatars(BuildContext context) {
    final maxAvatars = 3;
    final visibleParticipants =
        thread.participantNames.take(maxAvatars).toList();
    final remainingCount = thread.participantNames.length - maxAvatars;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Show up to 3 participant avatars
        ...visibleParticipants.asMap().entries.map((entry) {
          final index = entry.key;
          final name = entry.value;

          return Container(
            margin: EdgeInsets.only(left: index > 0 ? 4 : 0),
            child: CircleAvatar(
              radius: 10,
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          );
        }),

        // Show "+N" if more participants
        if (remainingCount > 0)
          Container(
            margin: const EdgeInsets.only(left: 4),
            child: Text(
              '+$remainingCount',
              style: ResponsiveTypography.caption2(context).copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
