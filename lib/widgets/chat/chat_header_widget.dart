import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Chat header widget
class ChatHeaderWidget extends StatelessWidget {

  const ChatHeaderWidget({
    super.key,
    required this.onClearChat,
    required this.onExportChat,
    required this.onSettings,
  });
  final VoidCallback onClearChat;
  final VoidCallback onExportChat;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // AI Tutor Info
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppTheme.radiusL),
              ),
              child: const Icon(
                Icons.smart_toy,
                color: Colors.white,
                size: 24,
              ),
            ),

            const SizedBox(width: AppTheme.spacingM),

            // Tutor Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Tutor',
                    style: AppTheme.headline6.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingXS),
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
                      const SizedBox(width: AppTheme.spacingS),
                      Text(
                        'Online',
                        style: AppTheme.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Action Buttons
            Row(
              children: [
                IconButton(
                  onPressed: onExportChat,
                  icon: const Icon(Icons.download),
                  color: Colors.white,
                  tooltip: 'Export Chat',
                ),
                IconButton(
                  onPressed: onClearChat,
                  icon: const Icon(Icons.clear_all),
                  color: Colors.white,
                  tooltip: 'Clear Chat',
                ),
                IconButton(
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings),
                  color: Colors.white,
                  tooltip: 'Settings',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
