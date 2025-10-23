import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Chat message widget
class ChatMessageWidget extends StatelessWidget {

  const ChatMessageWidget({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onCopy,
  });
  final dynamic message;
  final VoidCallback onRetry;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final isUser = message['isUser'] as bool? ?? false;
    final content = message['content'] as String? ?? '';
    final timestamp = message['timestamp'] as String? ?? '';
    final status = message['status'] as String? ?? 'sent';
    final isError = status == 'error';

    return Row(
      mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isUser) ...[
          // AI Avatar
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: const Icon(
              Icons.smart_toy,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: AppTheme.spacingS),
        ],

        // Message Content
        Flexible(
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: isUser 
                  ? AppTheme.primaryColor
                  : AppTheme.backgroundColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppTheme.radiusM),
                topRight: const Radius.circular(AppTheme.radiusM),
                bottomLeft: Radius.circular(isUser ? AppTheme.radiusM : AppTheme.radiusS),
                bottomRight: Radius.circular(isUser ? AppTheme.radiusS : AppTheme.radiusM),
              ),
              border: isUser 
                  ? null
                  : Border.all(
                      color: AppTheme.borderColor,
                    ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Message Text
                Text(
                  content,
                  style: AppTheme.bodyMedium.copyWith(
                    color: isUser ? Colors.white : AppTheme.textPrimary,
                  ),
                ),

                const SizedBox(height: AppTheme.spacingS),

                // Message Footer
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Timestamp
                    Text(
                      _formatTimestamp(timestamp),
                      style: AppTheme.bodySmall.copyWith(
                        color: isUser 
                            ? Colors.white70
                            : AppTheme.textSecondary,
                      ),
                    ),

                    // Status/Error Indicators
                    if (isUser) ...[
                      const SizedBox(width: AppTheme.spacingS),
                      _buildStatusIcon(status),
                    ],

                    // Action Buttons
                    if (isError) ...[
                      const SizedBox(width: AppTheme.spacingS),
                      GestureDetector(
                        onTap: onRetry,
                        child: Icon(
                          Icons.refresh,
                          size: 16,
                          color: isUser ? Colors.white70 : AppTheme.errorColor,
                        ),
                      ),
                    ],

                    if (!isUser) ...[
                      const SizedBox(width: AppTheme.spacingS),
                      GestureDetector(
                        onTap: onCopy,
                        child: const Icon(
                          Icons.copy,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),

        if (isUser) ...[
          const SizedBox(width: AppTheme.spacingS),
          // User Avatar
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: const Icon(
              Icons.person,
              color: Colors.white,
              size: 18,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusIcon(String status) {
    switch (status) {
      case 'sending':
        return const SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
          ),
        );
      case 'sent':
        return const Icon(
          Icons.check,
          size: 16,
          color: Colors.white70,
        );
      case 'delivered':
        return const Icon(
          Icons.done_all,
          size: 16,
          color: Colors.white70,
        );
      case 'error':
        return const Icon(
          Icons.error,
          size: 16,
          color: Colors.red,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  String _formatTimestamp(String timestamp) {
    if (timestamp.isEmpty) return '';

    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}m ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return timestamp;
    }
  }
}
