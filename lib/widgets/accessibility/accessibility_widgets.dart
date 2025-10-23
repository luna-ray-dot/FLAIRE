import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../../core/design/design_tokens.dart';

/// Accessibility UI widgets
///
/// Features:
/// - Accessibility settings panel
/// - Font size controls
/// - High contrast toggle
/// - Screen reader support indicators
/// - Motion reduction toggle

/// Accessibility settings panel
class AccessibilitySettingsPanel extends StatelessWidget {
  final double fontScale;
  final bool highContrastEnabled;
  final bool reduceMotion;
  final bool boldText;
  final Function(double) onFontScaleChanged;
  final Function(bool) onHighContrastChanged;
  final Function(bool) onReduceMotionChanged;
  final Function(bool) onBoldTextChanged;

  const AccessibilitySettingsPanel({
    super.key,
    required this.fontScale,
    required this.highContrastEnabled,
    required this.reduceMotion,
    required this.boldText,
    required this.onFontScaleChanged,
    required this.onHighContrastChanged,
    required this.onReduceMotionChanged,
    required this.onBoldTextChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Accessibility Settings',
            style: DesignTokens.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: DesignTokens.space2),
          Text(
            'Customize the app to meet your needs',
            style: DesignTokens.bodyMedium.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
          SizedBox(height: DesignTokens.space6),

          // Font size control
          _SettingSection(
            icon: Icons.format_size,
            title: 'Text Size',
            description: 'Adjust text size for better readability',
            child: Column(
              children: [
                Row(
                  children: [
                    Text('A', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Slider(
                        value: fontScale,
                        min: 0.8,
                        max: 2.0,
                        divisions: 12,
                        label: '${(fontScale * 100).round()}%',
                        onChanged: onFontScaleChanged,
                      ),
                    ),
                    Text('A', style: TextStyle(fontSize: 24)),
                  ],
                ),
                Text(
                  '${(fontScale * 100).round()}% of normal size',
                  style: DesignTokens.bodySmall.copyWith(
                    color: DesignTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: DesignTokens.space4),

          // High contrast toggle
          _SettingToggle(
            icon: Icons.contrast,
            title: 'High Contrast',
            description: 'Increase color contrast for better visibility',
            value: highContrastEnabled,
            onChanged: onHighContrastChanged,
          ),

          SizedBox(height: DesignTokens.space4),

          // Bold text toggle
          _SettingToggle(
            icon: Icons.format_bold,
            title: 'Bold Text',
            description: 'Make all text bold and easier to read',
            value: boldText,
            onChanged: onBoldTextChanged,
          ),

          SizedBox(height: DesignTokens.space4),

          // Reduce motion toggle
          _SettingToggle(
            icon: Icons.animation,
            title: 'Reduce Motion',
            description: 'Minimize animations and transitions',
            value: reduceMotion,
            onChanged: onReduceMotionChanged,
          ),
        ],
      ),
    );
  }
}

class _SettingSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  const _SettingSection({

    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        border: Border.all(color: DesignTokens.neutral200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(DesignTokens.space2),
                decoration: BoxDecoration(
                  color: DesignTokens.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
                ),
                child: Icon(
                  icon,
                  color: DesignTokens.primary,
                  size: 20,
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
                      ),
                    ),
                    SizedBox(height: DesignTokens.space1),
                    Text(
                      description,
                      style: DesignTokens.bodySmall.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space3),
          child,
        ],
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final Function(bool) onChanged;

  const _SettingToggle({

    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title. ${value ? 'Enabled' : 'Disabled'}. $description',
      toggled: value,
      child: Container(
        padding: EdgeInsets.all(DesignTokens.space4),
        decoration: BoxDecoration(
          color: value
              ? DesignTokens.primary.withValues(alpha: 0.1)
              : DesignTokens.backgroundElevated,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          border: Border.all(
            color: value ? DesignTokens.primary : DesignTokens.neutral200,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(DesignTokens.space2),
              decoration: BoxDecoration(
                color: value ? DesignTokens.primary : DesignTokens.neutral300,
                borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
              ),
              child: Icon(
                icon,
                color:
                    value ? DesignTokens.neutral0 : DesignTokens.textSecondary,
                size: 20,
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
                    ),
                  ),
                  SizedBox(height: DesignTokens.space1),
                  Text(
                    description,
                    style: DesignTokens.bodySmall.copyWith(
                      color: DesignTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: DesignTokens.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Accessible button with semantic labels
class AccessibleButton extends StatelessWidget {
  final String label;
  final String? hint;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;

  const AccessibleButton({
    super.key,
    required this.label,
    this.hint,
    this.onPressed,
    this.icon,
    this.primary = true,
  });

  @override
  Widget build(BuildContext context) {
    final semanticLabel =
        hint != null ? '$label button. $hint' : '$label button';

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: primary ? DesignTokens.primary : DesignTokens.neutral200,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: DesignTokens.space4,
              vertical: DesignTokens.space3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: primary
                        ? DesignTokens.neutral0
                        : DesignTokens.textPrimary,
                  ),
                  SizedBox(width: DesignTokens.space2),
                ],
                Text(
                  label,
                  style: DesignTokens.bodyMedium.copyWith(
                    color: primary
                        ? DesignTokens.neutral0
                        : DesignTokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen reader announcement widget
class ScreenReaderAnnouncement extends StatefulWidget {
  final String message;
  final bool assertive;

  const ScreenReaderAnnouncement({
    super.key,
    required this.message,
    this.assertive = false,
  });

  @override
  State<ScreenReaderAnnouncement> createState() =>
      _ScreenReaderAnnouncementState();
}

class _ScreenReaderAnnouncementState extends State<ScreenReaderAnnouncement> {
  @override
  void initState() {
    super.initState();
    _announce();
  }

  void _announce() {
    Future.delayed(Duration.zero, () {
      SemanticsService.announce(
        widget.message,
        TextDirection.ltr,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.message,
      liveRegion: true,
      child: const SizedBox.shrink(),
    );
  }
}

/// Focus indicator wrapper
class FocusIndicator extends StatelessWidget {
  final Widget child;
  final FocusNode? focusNode;

  const FocusIndicator({
    super.key,
    required this.child,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final node = focusNode ?? FocusNode();

    return Focus(
      focusNode: node,
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasFocus;

          return Container(
            decoration: BoxDecoration(
              border: hasFocus
                  ? Border.all(
                      color: DesignTokens.primary,
                      width: 2,
                    )
                  : null,
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: child,
          );
        },
      ),
    );
  }
}

/// Accessible card with semantic grouping
class AccessibleCard extends StatelessWidget {
  final String? label;
  final Widget child;
  final VoidCallback? onTap;

  const AccessibleCard({
    super.key,
    this.label,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final semanticChild = Semantics(
      label: label,
      button: onTap != null,
      container: true,
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          child: semanticChild,
        ),
      );
    }

    return semanticChild;
  }
}
