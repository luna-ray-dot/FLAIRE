import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../core/theme/theme_service.dart';
import '../haptic/haptic_widgets.dart';

/// Theme toggle widget for switching between light/dark modes
///
/// Features:
/// - Visual theme preview
/// - Haptic feedback on toggle
/// - System auto-switch option
/// - Animated transitions
/// - Icon indicators

/// Simple theme toggle button
class ThemeToggleButton extends StatelessWidget {
  final bool showLabel;
  final IconData? lightIcon;
  final IconData? darkIcon;

  const ThemeToggleButton({
    super.key,
    this.showLabel = false,
    this.lightIcon = Icons.light_mode,
    this.darkIcon = Icons.dark_mode,
  });

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = themeService.isDarkMode;

    return HapticIconButton(
      icon: isDark ? darkIcon! : lightIcon!,
      onPressed: () => themeService.toggleTheme(),
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      hapticType: HapticType.light,
    );
  }
}

/// Theme mode selector with all three options
class ThemeModeSelector extends StatelessWidget {
  final EdgeInsetsGeometry? padding;

  const ThemeModeSelector({
    super.key,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);

    return Container(
      padding: padding ?? EdgeInsets.all(DesignTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Theme',
            style: DesignTokens.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: DesignTokens.space3),
          _ThemeModeOption(
            title: 'Light',
            subtitle: 'Always use light theme',
            icon: Icons.light_mode,
            selected: themeService.themeMode == AppThemeMode.light,
            onTap: () => themeService.setThemeMode(AppThemeMode.light),
          ),
          SizedBox(height: DesignTokens.space2),
          _ThemeModeOption(
            title: 'Dark',
            subtitle: 'Always use dark theme',
            icon: Icons.dark_mode,
            selected: themeService.themeMode == AppThemeMode.dark,
            onTap: () => themeService.setThemeMode(AppThemeMode.dark),
          ),
          SizedBox(height: DesignTokens.space2),
          _ThemeModeOption(
            title: 'System',
            subtitle: 'Follow system setting',
            icon: Icons.settings_suggest,
            selected: themeService.themeMode == AppThemeMode.system,
            onTap: () => themeService.setThemeMode(AppThemeMode.system),
          ),
        ],
      ),
    );
  }
}

class _ThemeModeOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeModeOption({

    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return HapticCard(
      onTap: onTap,
      color: selected
          ? DesignTokens.primaryContainer
          : DesignTokens.backgroundElevated,
      borderRadius: DesignTokens.radiusMD,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(DesignTokens.space3),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: selected ? DesignTokens.primary : DesignTokens.neutral200,
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: Icon(
              icon,
              color: selected ? DesignTokens.neutral0 : DesignTokens.neutral600,
            ),
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: DesignTokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? DesignTokens.primary
                        : DesignTokens.textPrimary,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  subtitle,
                  style: DesignTokens.bodySmall.copyWith(
                    color: DesignTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            Icon(
              Icons.check_circle,
              color: DesignTokens.primary,
              size: DesignTokens.iconMD,
            ),
        ],
      ),
    );
  }
}

/// Animated theme switcher with visual preview
class AnimatedThemeSwitcher extends StatelessWidget {
  const AnimatedThemeSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = themeService.isDarkMode;

    return GestureDetector(
      onTap: () {
        HapticService.feedback(HapticType.light);
        themeService.toggleTheme();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: 72,
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
          color: isDark ? const Color(0xFF1E1E1E) : DesignTokens.primary,
          boxShadow: const [DesignTokens.shadowSM],
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: isDark ? 40 : 4,
              top: 4,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: DesignTokens.neutral0,
                  boxShadow: const [DesignTokens.shadowSM],
                ),
                child: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  size: 16,
                  color:
                      isDark ? const Color(0xFF1E1E1E) : DesignTokens.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Theme preview cards showing both themes side by side
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);

    return Row(
      children: [
        Expanded(
          child: _ThemePreviewCard(
            title: 'Light',
            isLight: true,
            selected: themeService.themeMode == AppThemeMode.light,
            onTap: () => themeService.setThemeMode(AppThemeMode.light),
          ),
        ),
        SizedBox(width: DesignTokens.space3),
        Expanded(
          child: _ThemePreviewCard(
            title: 'Dark',
            isLight: false,
            selected: themeService.themeMode == AppThemeMode.dark,
            onTap: () => themeService.setThemeMode(AppThemeMode.dark),
          ),
        ),
      ],
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  final String title;
  final bool isLight;
  final bool selected;
  final VoidCallback onTap;

  const _ThemePreviewCard({

    required this.title,
    required this.isLight,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isLight ? DesignTokens.neutral0 : const Color(0xFF121212);
    final textColor =
        isLight ? DesignTokens.textPrimary : const Color(0xFFE0E0E0);

    return HapticCard(
      onTap: onTap,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      borderRadius: DesignTokens.radiusMD,
      boxShadow: selected ? DesignTokens.elevationMD : DesignTokens.elevationSM,
      child: Container(
        decoration: BoxDecoration(
          border: selected
              ? Border.all(color: DesignTokens.primary, width: 2)
              : null,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Preview area
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(DesignTokens.radiusMD),
                  topRight: Radius.circular(DesignTokens.radiusMD),
                ),
              ),
              padding: EdgeInsets.all(DesignTokens.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 8,
                    decoration: BoxDecoration(
                      color: DesignTokens.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  SizedBox(height: DesignTokens.space2),
                  Container(
                    width: 60,
                    height: 6,
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  SizedBox(height: DesignTokens.space1),
                  Container(
                    width: 80,
                    height: 6,
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
            // Title area
            Container(
              padding: EdgeInsets.all(DesignTokens.space3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: DesignTokens.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? DesignTokens.primary
                          : DesignTokens.textPrimary,
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle,
                      color: DesignTokens.primary,
                      size: 20,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
