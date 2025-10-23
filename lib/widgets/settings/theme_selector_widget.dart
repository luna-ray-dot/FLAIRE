import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Theme selector widget
class ThemeSelectorWidget extends StatelessWidget {

  const ThemeSelectorWidget({
    super.key,
    required this.onThemeChanged,
  });
  final Function(String) onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final themes = [
      {'name': 'Light', 'value': 'light', 'color': Colors.white},
      {'name': 'Dark', 'value': 'dark', 'color': Colors.grey[800]!},
      {'name': 'System', 'value': 'system', 'color': Colors.blue},
    ];

    return Column(
      children: [
        // Theme Options
        ...themes.map((theme) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
            child: InkWell(
              onTap: () => onThemeChanged(theme['value'] as String),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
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
                    // Theme Color Indicator
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: theme['color'] as Color,
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                        border: Border.all(
                          color: AppTheme.borderColor,
                        ),
                      ),
                    ),

                    const SizedBox(width: AppTheme.spacingM),

                    // Theme Name
                    Expanded(
                      child: Text(
                        theme['name'] as String,
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    // Selection Indicator
                    const Icon(
                      Icons.radio_button_unchecked,
                      color: AppTheme.textTertiary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: AppTheme.spacingM),

        // Theme Description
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
                  'Choose your preferred theme. System theme will automatically switch between light and dark based on your device settings.',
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
