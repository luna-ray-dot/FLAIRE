import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Notification settings widget
class NotificationSettingsWidget extends StatefulWidget {

  const NotificationSettingsWidget({
    super.key,
    required this.onNotificationSettingsChanged,
  });
  final Function(Map<String, bool>) onNotificationSettingsChanged;

  @override
  State<NotificationSettingsWidget> createState() => _NotificationSettingsWidgetState();
}

class _NotificationSettingsWidgetState extends State<NotificationSettingsWidget> {
  final Map<String, bool> _notificationSettings = {
    'study_reminders': true,
    'exam_notifications': true,
    'achievement_alerts': true,
    'weekly_reports': false,
    'marketing_emails': false,
  };

  @override
  Widget build(BuildContext context) {
    final notificationTypes = [
      {
        'key': 'study_reminders',
        'title': 'Study Reminders',
        'subtitle': 'Daily study session reminders',
        'icon': Icons.school,
      },
      {
        'key': 'exam_notifications',
        'title': 'Exam Notifications',
        'subtitle': 'Upcoming exam alerts',
        'icon': Icons.quiz,
      },
      {
        'key': 'achievement_alerts',
        'title': 'Achievement Alerts',
        'subtitle': 'New achievement notifications',
        'icon': Icons.emoji_events,
      },
      {
        'key': 'weekly_reports',
        'title': 'Weekly Reports',
        'subtitle': 'Weekly progress summaries',
        'icon': Icons.analytics,
      },
      {
        'key': 'marketing_emails',
        'title': 'Marketing Emails',
        'subtitle': 'Product updates and offers',
        'icon': Icons.email,
      },
    ];

    return Column(
      children: [
        // Notification Types
        ...notificationTypes.map((type) {
          final key = type['key'] as String;
          final title = type['title'] as String;
          final subtitle = type['subtitle'] as String;
          final icon = type['icon'] as IconData;
          final isEnabled = _notificationSettings[key] ?? false;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                border: Border.all(
                  color: AppTheme.borderColor,
                ),
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    ),
                    child: Icon(
                      icon,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                  ),

                  const SizedBox(width: AppTheme.spacingM),

                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTheme.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingXS),
                        Text(
                          subtitle,
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Toggle Switch
                  Switch(
                    value: isEnabled,
                    onChanged: (value) {
                      setState(() {
                        _notificationSettings[key] = value;
                      });
                      widget.onNotificationSettingsChanged(_notificationSettings);
                    },
                    activeThumbColor: AppTheme.primaryColor,
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: AppTheme.spacingM),

        // Notification Info
        Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'You can customize your notification preferences here. Disabled notifications will not be sent to your device.',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
