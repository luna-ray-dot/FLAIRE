import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';

/// Theme selector widget with current selection indicator
class ThemeSelectorWidget extends StatelessWidget {
  const ThemeSelectorWidget({
    super.key,
    required this.onThemeChanged,
  });
  final Function(String) onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final currentTheme = themeProvider.themeModeString;

    final themes = [
      {
        'name': 'Light',
        'value': 'light',
        'color': Colors.white,
        'icon': Icons.light_mode
      },
      {
        'name': 'Dark',
        'value': 'dark',
        'color': Colors.grey[800]!,
        'icon': Icons.dark_mode
      },
      {
        'name': 'System',
        'value': 'system',
        'color': Colors.blue,
        'icon': Icons.settings_suggest
      },
    ];

    return Column(
      children: [
        // Theme Options
        ...themes.map((theme) {
          final isSelected = currentTheme == theme['value'];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
            child: InkWell(
              onTap: () => onThemeChanged(theme['value'] as String),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Theme Color Indicator
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : theme['color'] as Color,
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                      child: Icon(
                        theme['icon'] as IconData,
                        color: isSelected || theme['value'] == 'dark'
                            ? Colors.white
                            : Colors.black54,
                        size: 18,
                      ),
                    ),

                    const SizedBox(width: AppTheme.spacingM),

                    // Theme Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            theme['name'] as String,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                          ),
                          if (isSelected)
                            Text(
                              'Currently active',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                        ],
                      ),
                    ),

                    // Selection Indicator
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        key: ValueKey(isSelected),
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).disabledColor,
                        size: 24,
                      ),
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
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'Choose your preferred theme. System theme will automatically switch between light and dark based on your device settings.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.color
                            ?.withValues(alpha: 0.8),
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
