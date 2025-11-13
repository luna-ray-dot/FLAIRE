import 'package:flutter/material.dart';
import '../../../models/usage_analytics.dart';
import '../../../utils/token_counter.dart';

/// Top conversations list widget
class TopConversationsList extends StatelessWidget {
  final UsageAnalytics analytics;

  const TopConversationsList({
    super.key,
    required this.analytics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (analytics.topConversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'No conversations found',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Conversations by Cost',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: analytics.topConversations.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final conv = analytics.topConversations[index];
                return _ConversationTile(conversation: conv, rank: index + 1);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final ConversationStats conversation;
  final int rank;

  const _ConversationTile({
    required this.conversation,
    required this.rank,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: _getRankColor(),
        child: Text(
          rank.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        conversation.title,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            '${conversation.messageCount} messages • ${conversation.modelName ?? "Unknown"}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.text_fields,
                size: 14,
                color: theme.textTheme.bodySmall?.color,
              ),
              const SizedBox(width: 4),
              Text(
                TokenCounter.formatTokenCount(conversation.totalTokens),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(width: 16),
              Icon(
                Icons.attach_money,
                size: 14,
                color: theme.textTheme.bodySmall?.color,
              ),
              Text(
                '\$${conversation.totalCost.toStringAsFixed(4)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
      trailing: _buildCostBadge(theme),
    );
  }

  Widget _buildCostBadge(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getCostColor().withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '\$${conversation.totalCost.toStringAsFixed(2)}',
        style: TextStyle(
          color: _getCostColor(),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Color _getRankColor() {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey;
      case 3:
        return Colors.brown;
      default:
        return Colors.blue;
    }
  }

  Color _getCostColor() {
    if (conversation.totalCost > 1.0) {
      return Colors.red;
    } else if (conversation.totalCost > 0.1) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }
}
