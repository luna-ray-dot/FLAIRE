import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

// =============================================================================
// ACCESSIBILITY UTILITIES
// Helpers for adding semantic labels, screen reader support, and WCAG compliance
// =============================================================================

/// Semantic wrapper for interactive elements
class AccessibleTap extends StatelessWidget {
  const AccessibleTap({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
    this.hint,
    this.isButton = false,
    this.isSelected,
    this.isEnabled = true,
    this.onLongPress,
    this.excludeSemantics = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String label;
  final String? hint;
  final bool isButton;
  final bool? isSelected;
  final bool isEnabled;
  final bool excludeSemantics;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      hint: hint,
      button: isButton,
      enabled: isEnabled,
      selected: isSelected,
      excludeSemantics: excludeSemantics,
      onTap: isEnabled ? onTap : null,
      onLongPress: isEnabled ? onLongPress : null,
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        onLongPress: isEnabled ? onLongPress : null,
        child: child,
      ),
    );
  }
}

/// Semantic wrapper for images
class AccessibleImage extends StatelessWidget {
  const AccessibleImage({
    super.key,
    required this.child,
    required this.semanticLabel,
    this.isDecorative = false,
  });

  final Widget child;
  final String semanticLabel;
  final bool isDecorative;

  @override
  Widget build(BuildContext context) {
    if (isDecorative) {
      return ExcludeSemantics(child: child);
    }

    return Semantics(
      image: true,
      label: semanticLabel,
      child: child,
    );
  }
}

/// Semantic heading for screen readers
class AccessibleHeading extends StatelessWidget {
  const AccessibleHeading({
    super.key,
    required this.text,
    this.level = 1,
    this.style,
  });

  final String text;
  final int level;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: text,
      child: Text(
        text,
        style: style ?? _getStyleForLevel(context, level),
      ),
    );
  }

  TextStyle _getStyleForLevel(BuildContext context, int level) {
    final theme = Theme.of(context).textTheme;
    switch (level) {
      case 1:
        return theme.headlineLarge!;
      case 2:
        return theme.headlineMedium!;
      case 3:
        return theme.headlineSmall!;
      case 4:
        return theme.titleLarge!;
      case 5:
        return theme.titleMedium!;
      default:
        return theme.titleSmall!;
    }
  }
}

/// Focus-aware wrapper with visible focus indicator
class FocusableWidget extends StatefulWidget {
  const FocusableWidget({
    super.key,
    required this.child,
    this.onFocusChange,
    this.focusColor,
    this.borderRadius = 8,
    this.focusBorderWidth = 2,
  });

  final Widget child;
  final ValueChanged<bool>? onFocusChange;
  final Color? focusColor;
  final double borderRadius;
  final double focusBorderWidth;

  @override
  State<FocusableWidget> createState() => _FocusableWidgetState();
}

class _FocusableWidgetState extends State<FocusableWidget> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final effectiveFocusColor =
        widget.focusColor ?? Theme.of(context).colorScheme.primary;

    return Focus(
      onFocusChange: (hasFocus) {
        setState(() => _isFocused = hasFocus);
        widget.onFocusChange?.call(hasFocus);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: _isFocused
              ? Border.all(
                  color: effectiveFocusColor,
                  width: widget.focusBorderWidth,
                )
              : null,
          boxShadow: _isFocused
              ? [
                  BoxShadow(
                    color: effectiveFocusColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Live region for dynamic content announcements
class LiveRegion extends StatefulWidget {
  const LiveRegion({
    super.key,
    required this.child,
    this.politeness = Assertiveness.polite,
  });

  final Widget child;
  final Assertiveness politeness;

  /// Announce a message to screen readers
  /// Usage: LiveRegion.announce('message')
  static Future<void> announce(String message) async {
    await SemanticsService.announce(message, TextDirection.ltr);
  }

  @override
  State<LiveRegion> createState() => _LiveRegionState();
}

class _LiveRegionState extends State<LiveRegion> {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: widget.politeness == Assertiveness.assertive,
      child: widget.child,
    );
  }
}

enum Assertiveness { polite, assertive }

/// Accessible slider with value announcement
class AccessibleSlider extends StatelessWidget {
  const AccessibleSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.valueFormatter,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final String label;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double)? valueFormatter;

  @override
  Widget build(BuildContext context) {
    final formattedValue =
        valueFormatter?.call(value) ?? value.toStringAsFixed(1);

    return Semantics(
      label: '$label: $formattedValue',
      slider: true,
      value: formattedValue,
      increasedValue: valueFormatter?.call(
              (value + (max - min) / (divisions ?? 10)).clamp(min, max)) ??
          '',
      decreasedValue: valueFormatter?.call(
              (value - (max - min) / (divisions ?? 10)).clamp(min, max)) ??
          '',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(formattedValue),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Skip to content link for keyboard navigation
class SkipToContentLink extends StatelessWidget {
  const SkipToContentLink({
    super.key,
    required this.focusNode,
    this.label = 'Skip to main content',
  });

  final FocusNode focusNode;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: Focus(
        autofocus: true,
        child: GestureDetector(
          onTap: () => focusNode.requestFocus(),
          child: Container(
            padding: const EdgeInsets.all(8),
            color: Theme.of(context).colorScheme.primary,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keyboard shortcut handler
class KeyboardShortcuts extends StatelessWidget {
  const KeyboardShortcuts({
    super.key,
    required this.child,
    required this.shortcuts,
  });

  final Widget child;
  final Map<ShortcutActivator, VoidCallback> shortcuts;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: {
        for (final entry in shortcuts.entries)
          entry.key: VoidCallbackIntent(entry.value),
      },
      child: Actions(
        actions: {
          VoidCallbackIntent: CallbackAction<VoidCallbackIntent>(
            onInvoke: (intent) => intent.callback(),
          ),
        },
        child: Focus(
          autofocus: true,
          child: child,
        ),
      ),
    );
  }
}

class VoidCallbackIntent extends Intent {
  const VoidCallbackIntent(this.callback);
  final VoidCallback callback;
}

// =============================================================================
// COLOR CONTRAST UTILITIES
// =============================================================================

/// Check WCAG color contrast ratio
class ContrastChecker {
  /// Calculate relative luminance
  static double getLuminance(Color color) {
    final r = color.red / 255;
    final g = color.green / 255;
    final b = color.blue / 255;

    final rLinear = r <= 0.03928 ? r / 12.92 : pow((r + 0.055) / 1.055, 2.4);
    final gLinear = g <= 0.03928 ? g / 12.92 : pow((g + 0.055) / 1.055, 2.4);
    final bLinear = b <= 0.03928 ? b / 12.92 : pow((b + 0.055) / 1.055, 2.4);

    return 0.2126 * rLinear + 0.7152 * gLinear + 0.0722 * bLinear;
  }

  static double pow(double base, double exponent) {
    return base < 0 ? 0 : _pow(base, exponent);
  }

  static double _pow(double base, double exponent) {
    if (exponent == 0) return 1;
    if (exponent == 1) return base;

    double result = 1;
    final intPart = exponent.toInt();
    final fracPart = exponent - intPart;

    for (int i = 0; i < intPart; i++) {
      result *= base;
    }

    if (fracPart > 0) {
      // Approximate fractional power using natural log
      result *= _expApprox(fracPart * _logApprox(base));
    }

    return result;
  }

  static double _logApprox(double x) {
    if (x <= 0) return double.negativeInfinity;
    double result = 0;
    while (x > 2) {
      x /= 2;
      result += 0.693147;
    }
    while (x < 0.5) {
      x *= 2;
      result -= 0.693147;
    }
    x -= 1;
    double term = x;
    for (int i = 2; i <= 10; i++) {
      result += (i % 2 == 0 ? -1 : 1) * term / (i - 1);
      term *= x;
    }
    return result;
  }

  static double _expApprox(double x) {
    double result = 1;
    double term = 1;
    for (int i = 1; i <= 20; i++) {
      term *= x / i;
      result += term;
    }
    return result;
  }

  /// Calculate contrast ratio between two colors
  static double getContrastRatio(Color foreground, Color background) {
    final lum1 = getLuminance(foreground);
    final lum2 = getLuminance(background);

    final lighter = lum1 > lum2 ? lum1 : lum2;
    final darker = lum1 > lum2 ? lum2 : lum1;

    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Check if contrast meets WCAG AA for normal text (4.5:1)
  static bool meetsAA(Color foreground, Color background) {
    return getContrastRatio(foreground, background) >= 4.5;
  }

  /// Check if contrast meets WCAG AA for large text (3:1)
  static bool meetsAALarge(Color foreground, Color background) {
    return getContrastRatio(foreground, background) >= 3.0;
  }

  /// Check if contrast meets WCAG AAA (7:1)
  static bool meetsAAA(Color foreground, Color background) {
    return getContrastRatio(foreground, background) >= 7.0;
  }

  /// Get a contrasting text color (black or white)
  static Color getContrastingTextColor(Color background) {
    final luminance = getLuminance(background);
    return luminance > 0.179 ? Colors.black : Colors.white;
  }

  /// Adjust color to meet minimum contrast
  static Color adjustForContrast(
    Color foreground,
    Color background, {
    double minRatio = 4.5,
  }) {
    final currentRatio = getContrastRatio(foreground, background);
    if (currentRatio >= minRatio) return foreground;

    final bgLum = getLuminance(background);

    // Try darkening or lightening the foreground
    final hsl = HSLColor.fromColor(foreground);

    if (bgLum > 0.5) {
      // Dark text on light background - make text darker
      for (double l = hsl.lightness; l >= 0; l -= 0.05) {
        final adjusted = hsl.withLightness(l).toColor();
        if (getContrastRatio(adjusted, background) >= minRatio) {
          return adjusted;
        }
      }
    } else {
      // Light text on dark background - make text lighter
      for (double l = hsl.lightness; l <= 1; l += 0.05) {
        final adjusted = hsl.withLightness(l).toColor();
        if (getContrastRatio(adjusted, background) >= minRatio) {
          return adjusted;
        }
      }
    }

    // Fallback to black or white
    return getContrastingTextColor(background);
  }
}

// =============================================================================
// ACCESSIBLE FORM WIDGETS
// =============================================================================

/// Accessible text field with proper labels and hints
class AccessibleTextField extends StatelessWidget {
  const AccessibleTextField({
    super.key,
    required this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.onChanged,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
  });

  final String label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: label,
      hint: hint,
      enabled: enabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 4),

          // Text Field
          TextField(
            controller: controller,
            onChanged: onChanged,
            obscureText: obscureText,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            minLines: minLines,
            maxLength: maxLength,
            enabled: enabled,
            readOnly: readOnly,
            autofocus: autofocus,
            focusNode: focusNode,
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),

          // Error message for screen readers
          if (errorText != null)
            Semantics(
              liveRegion: true,
              child: Text(
                errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Accessible checkbox with proper label
class AccessibleCheckbox extends StatelessWidget {
  const AccessibleCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.subtitle,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final String label;
  final String? subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      enabled: enabled,
      label: label,
      hint: subtitle,
      child: InkWell(
        onTap: enabled ? () => onChanged?.call(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: value,
                onChanged: enabled ? onChanged : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color
                                  ?.withValues(alpha: 0.7),
                            ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Accessible radio group
class AccessibleRadioGroup<T> extends StatelessWidget {
  const AccessibleRadioGroup({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    required this.groupLabel,
    this.orientation = Axis.vertical,
  });

  final T? value;
  final ValueChanged<T?> onChanged;
  final List<AccessibleRadioOption<T>> options;
  final String groupLabel;
  final Axis orientation;

  @override
  Widget build(BuildContext context) {
    final children = options.map((option) {
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: value == option.value,
        label: option.label,
        child: RadioListTile<T>(
          value: option.value,
          groupValue: value,
          onChanged: onChanged,
          title: Text(option.label),
          subtitle: option.subtitle != null ? Text(option.subtitle!) : null,
        ),
      );
    }).toList();

    return Semantics(
      label: groupLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              groupLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (orientation == Axis.vertical)
            ...children
          else
            Wrap(children: children),
        ],
      ),
    );
  }
}

class AccessibleRadioOption<T> {
  const AccessibleRadioOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

// =============================================================================
// REDUCED MOTION UTILITIES
// =============================================================================

/// Get animation duration based on accessibility settings
Duration getAccessibleDuration(
  BuildContext context,
  Duration defaultDuration, {
  Duration? reducedMotionDuration,
}) {
  final mediaQuery = MediaQuery.of(context);

  if (mediaQuery.disableAnimations) {
    return reducedMotionDuration ?? Duration.zero;
  }

  return defaultDuration;
}

/// Wrapper that respects reduced motion preferences
class ReducedMotionWrapper extends StatelessWidget {
  const ReducedMotionWrapper({
    super.key,
    required this.child,
    required this.reducedChild,
  });

  final Widget child;
  final Widget reducedChild;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    if (mediaQuery.disableAnimations) {
      return reducedChild;
    }

    return child;
  }
}

// =============================================================================
// TOUCH TARGET UTILITIES
// =============================================================================

/// Minimum touch target size wrapper (48x48 per WCAG)
class MinimumTouchTarget extends StatelessWidget {
  const MinimumTouchTarget({
    super.key,
    required this.child,
    this.minSize = 48.0,
  });

  final Widget child;
  final double minSize;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSize,
        minHeight: minSize,
      ),
      child: Center(child: child),
    );
  }
}

/// Icon button with accessible touch target
class AccessibleIconButton extends StatelessWidget {
  const AccessibleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.size = 24,
    this.padding = const EdgeInsets.all(12),
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final double size;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      enabled: onPressed != null,
      child: Tooltip(
        message: tooltip,
        child: MinimumTouchTarget(
          child: IconButton(
            icon: Icon(icon, size: size, color: color),
            onPressed: onPressed,
            padding: padding,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// EXTENSIONS
// =============================================================================

extension AccessibilityExtensions on BuildContext {
  /// Check if screen reader is active
  bool get isScreenReaderActive {
    return MediaQuery.of(this).accessibleNavigation;
  }

  /// Check if animations should be reduced
  bool get shouldReduceMotion {
    return MediaQuery.of(this).disableAnimations;
  }

  /// Check if bold text is enabled
  bool get isBoldTextEnabled {
    return MediaQuery.of(this).boldText;
  }

  /// Get text scale factor
  double get textScaleFactor {
    return MediaQuery.textScalerOf(this).scale(1.0);
  }

  /// Announce to screen reader
  Future<void> announceToScreenReader(String message) async {
    await SemanticsService.announce(message, Directionality.of(this));
  }
}

extension AccessibleTextStyle on TextStyle {
  /// Scale text for accessibility
  TextStyle accessibleScale(BuildContext context) {
    final scaleFactor = MediaQuery.textScalerOf(context).scale(1.0);
    return copyWith(
      fontSize: (fontSize ?? 14) * scaleFactor,
    );
  }
}
