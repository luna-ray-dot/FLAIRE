import 'package:flutter/material.dart';
import '../../config/responsive_typography.dart';
import '../../models/groups/group_message.dart';

/// Widget to display reaction summary on a message
/// Shows reaction counts and allows viewing who reacted
class ReactionSummary extends StatelessWidget {
  /// The message with reactions
  final GroupMessage message;

  /// Current user's ID
  final String currentUserId;

  /// Callback when user taps a reaction to add/remove
  final Function(String emoji) onReactionTap;

  /// Callback to show detailed reaction viewer
  final VoidCallback? onShowDetails;

  const ReactionSummary({
    super.key,
    required this.message,
    required this.currentUserId,
    required this.onReactionTap,
    this.onShowDetails,
  });

  @override
  Widget build(BuildContext context) {
    final reactions = message.reactionsByType;
    if (reactions == null || reactions.isEmpty) {
      return const SizedBox.shrink();
    }

    // Sort reactions by count (descending)
    final sortedReactions = reactions.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    // Limit to top 3 reactions for compact display
    final displayReactions = sortedReactions.take(3).toList();
    final hasMore = sortedReactions.length > 3;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          ...displayReactions.map(
              (entry) => _buildReactionChip(context, entry.key, entry.value)),
          if (hasMore) _buildMoreChip(context, sortedReactions.length - 3),
        ],
      ),
    );
  }

  Widget _buildReactionChip(
    BuildContext context,
    String emoji,
    List<String> userIds,
  ) {
    final bool isCurrentUserReacted = userIds.contains(currentUserId);
    final int count = userIds.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onReactionTap(emoji),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isCurrentUserReacted
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCurrentUserReacted
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context)
                      .colorScheme
                      .outline
                      .withValues(alpha: 0.3),
              width: isCurrentUserReacted ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 14),
              ),
              if (count > 1) ...[
                const SizedBox(width: 4),
                Text(
                  count.toString(),
                  style: ResponsiveTypography.label2(context).copyWith(
                    color: isCurrentUserReacted
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: isCurrentUserReacted
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMoreChip(BuildContext context, int additionalCount) {
    return InkWell(
      onTap: onShowDetails,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          '+$additionalCount',
          style: ResponsiveTypography.label2(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// Dialog to show detailed reaction information
class ReactionDetailsDialog extends StatelessWidget {
  final GroupMessage message;
  final Map<String, String> userIdToName;

  const ReactionDetailsDialog({
    super.key,
    required this.message,
    required this.userIdToName,
  });

  @override
  Widget build(BuildContext context) {
    // Sort reactions by count
    final reactions = message.reactionsByType ?? {};
    final sortedReactions = reactions.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 400,
          maxHeight: 500,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Reactions',
                  style: ResponsiveTypography.title2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Total reactions count
            Text(
              '${message.reactions.length} ${message.reactions.length == 1 ? 'person' : 'people'} reacted',
              style: ResponsiveTypography.body2(context).copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // Reactions list
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: sortedReactions.length,
                itemBuilder: (context, index) {
                  final entry = sortedReactions[index];
                  return _buildReactionSection(
                    context,
                    entry.key,
                    entry.value,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionSection(
    BuildContext context,
    String emoji,
    List<String> userIds,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Emoji and count
          Row(
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 8),
              Text(
                '${userIds.length}',
                style: ResponsiveTypography.label1(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Users who reacted
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: userIds.map((userId) {
              final userName = userIdToName[userId] ?? 'Unknown User';
              return Chip(
                label: Text(
                  userName,
                  style: ResponsiveTypography.label2(context),
                ),
                avatar: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
