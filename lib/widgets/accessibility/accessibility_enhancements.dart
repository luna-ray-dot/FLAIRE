import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Accessibility Enhancements for WCAG AA Compliance
///
/// Provides:
/// - Screen reader support
/// - Keyboard navigation
/// - High contrast support
/// - Focus management
/// - Semantic markup
/// - Voice control support
class AccessibilityEnhancements {
  /// Ensure minimum touch target size
  static Widget ensureAccessibleTouchTarget({
    required Widget child,
    double? minSize,
  }) {
    final size = minSize ?? MobileFirstDesignSystem.touchTargetMin;
    return Semantics(
      button: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: size,
          minHeight: size,
        ),
        child: child,
      ),
    );
  }

  /// Add semantic labels for screen readers
  static Widget addSemanticLabel({
    required Widget child,
    required String label,
    String? hint,
    bool isButton = false,
    bool isHeader = false,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      button: isButton,
      header: isHeader,
      child: child,
    );
  }

  /// Ensure proper focus management
  static Widget ensureFocusManagement({
    required Widget child,
    required FocusNode focusNode,
    bool autofocus = false,
  }) {
    return Focus(
      focusNode: focusNode,
      autofocus: autofocus,
      child: child,
    );
  }

  /// Add keyboard navigation support
  static Widget addKeyboardNavigation({
    required Widget child,
    VoidCallback? onEnter,
    VoidCallback? onEscape,
  }) {
    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.enter && onEnter != null) {
            onEnter();
          } else if (event.logicalKey == LogicalKeyboardKey.escape &&
              onEscape != null) {
            onEscape();
          }
        }
      },
      child: child,
    );
  }
}

/// Accessible Button with proper semantics
class AccessibleButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? semanticLabel;
  final String? semanticHint;
  final ButtonStyle? style;
  final bool isDestructive;

  const AccessibleButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.semanticLabel,
    this.semanticHint,
    this.style,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? text,
      hint: semanticHint,
      button: true,
      enabled: onPressed != null,
      child: ElevatedButton(
        onPressed: onPressed,
        style: style ?? MobileFirstButtonStyles.primary,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon),
              const SizedBox(width: 8),
            ],
            Text(text),
          ],
        ),
      ),
    );
  }
}

/// Accessible Card with proper semantics
class AccessibleCard extends StatelessWidget {
  final Widget child;
  final String? semanticLabel;
  final String? semanticHint;
  final VoidCallback? onTap;
  final bool isInteractive;

  const AccessibleCard({
    super.key,
    required this.child,
    this.semanticLabel,
    this.semanticHint,
    this.onTap,
    this.isInteractive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      button: isInteractive,
      enabled: isInteractive,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
          child: child,
        ),
      ),
    );
  }
}

/// Accessible List Tile with proper semantics
class AccessibleListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final String? semanticHint;
  final bool isSelected;

  const AccessibleListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.semanticLabel,
    this.semanticHint,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? title,
      hint: semanticHint ?? subtitle,
      button: onTap != null,
      selected: isSelected,
      enabled: onTap != null,
      child: ListTile(
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle!) : null,
        leading: leading,
        trailing: trailing,
        onTap: onTap,
        selected: isSelected,
      ),
    );
  }
}

/// Accessible Input Field with proper semantics
class AccessibleInputField extends StatelessWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final bool enabled;
  final int? maxLines;
  final int? maxLength;
  final String? semanticLabel;
  final String? semanticHint;

  const AccessibleInputField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.semanticLabel,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? label,
      hint: semanticHint ?? hint,
      textField: true,
      enabled: enabled,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        enabled: enabled,
        maxLines: maxLines,
        maxLength: maxLength,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: enabled
              ? Colors.grey.withValues(alpha: 0.05)
              : Colors.grey.withValues(alpha: 0.1),
          border: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            borderSide: BorderSide(
              color: Colors.grey.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            borderSide: BorderSide(
              color: Colors.grey.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            borderSide: const BorderSide(
              color: AppTheme.primaryColor,
              width: 2,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            borderSide: const BorderSide(
              color: AppTheme.errorColor,
              width: 1,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            borderSide: const BorderSide(
              color: AppTheme.errorColor,
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: MobileFirstDesignSystem.spacingM,
            vertical: MobileFirstDesignSystem.spacingM,
          ),
        ),
      ),
    );
  }
}

/// Accessible Navigation with proper semantics
class AccessibleNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final List<AccessibleNavigationItem> items;

  const AccessibleNavigation({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Bottom navigation',
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onIndexChanged,
        type: BottomNavigationBarType.fixed,
        items: items.map((item) {
          return BottomNavigationBarItem(
            icon: Semantics(
              label: item.label,
              hint: item.hint,
              child: Icon(item.icon),
            ),
            activeIcon: Semantics(
              label: '${item.label}, selected',
              hint: item.hint,
              child: Icon(item.activeIcon),
            ),
            label: item.label,
          );
        }).toList(),
      ),
    );
  }
}

/// Accessible Progress Indicator
class AccessibleProgressIndicator extends StatelessWidget {
  final double value;
  final String? semanticLabel;
  final String? semanticHint;
  final Color? color;
  final Color? backgroundColor;

  const AccessibleProgressIndicator({
    super.key,
    required this.value,
    this.semanticLabel,
    this.semanticHint,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (value * 100).round();

    return Semantics(
      label: semanticLabel ?? 'Progress: $percentage%',
      hint: semanticHint,
      child: LinearProgressIndicator(
        value: value,
        color: color ?? AppTheme.primaryColor,
        backgroundColor: backgroundColor ?? Colors.grey[300],
      ),
    );
  }
}

/// Accessible Switch with proper semantics
class AccessibleSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;
  final String? semanticHint;

  const AccessibleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      toggled: value,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }
}

/// Accessible Checkbox with proper semantics
class AccessibleCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final String? semanticLabel;
  final String? semanticHint;

  const AccessibleCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      checked: value,
      child: Checkbox(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }
}

/// Accessible Radio Button with proper semantics
class AccessibleRadio<T> extends StatelessWidget {
  final T value;
  final T? groupValue;
  final ValueChanged<T?> onChanged;
  final String? semanticLabel;
  final String? semanticHint;

  const AccessibleRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.semanticLabel,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      checked: value == groupValue,
      child: Radio<T>(
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }
}

/// Accessible Slider with proper semantics
class AccessibleSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String? semanticLabel;
  final String? semanticHint;

  const AccessibleSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    this.divisions,
    this.semanticLabel,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? 'Slider: ${value.round()}',
      hint: semanticHint,
      slider: true,
      child: Slider(
        value: value,
        onChanged: onChanged,
        min: min,
        max: max,
        divisions: divisions,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }
}

/// Accessible Tab Bar with proper semantics
class AccessibleTabBar extends StatelessWidget {
  final TabController controller;
  final List<AccessibleTab> tabs;

  const AccessibleTabBar({
    super.key,
    required this.controller,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tab navigation',
      child: TabBar(
        controller: controller,
        tabs: tabs.map((tab) {
          return Semantics(
            label: tab.label,
            hint: tab.hint,
            button: true,
            child: Tab(
              icon: Icon(tab.icon),
              text: tab.label,
            ),
          );
        }).toList(),
        indicatorColor: AppTheme.primaryColor,
        labelColor: AppTheme.primaryColor,
        unselectedLabelColor: AppTheme.textSecondary,
      ),
    );
  }
}

// Data Models
class AccessibleNavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? hint;

  const AccessibleNavigationItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.hint,
  });
}

class AccessibleTab {
  final IconData icon;
  final String label;
  final String? hint;

  const AccessibleTab({
    required this.icon,
    required this.label,
    this.hint,
  });
}
