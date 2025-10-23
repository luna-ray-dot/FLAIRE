import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/design_tokens.dart';

/// Comprehensive haptic feedback widgets and utilities
///
/// Provides premium feel throughout the app with tactile responses.

/// Haptic feedback types
enum HapticType {
  /// Light impact (selection change)
  light,

  /// Medium impact (button press)
  medium,

  /// Heavy impact (error or important action)
  heavy,

  /// Selection (scrolling through options)
  selection,

  /// Success vibration
  success,

  /// Warning vibration
  warning,

  /// Error vibration
  error,
}

/// Haptic feedback service
class HapticService {
  /// Trigger haptic feedback
  static Future<void> feedback(HapticType type) async {
    switch (type) {
      case HapticType.light:
        await HapticFeedback.lightImpact();
        break;
      case HapticType.medium:
        await HapticFeedback.mediumImpact();
        break;
      case HapticType.heavy:
        await HapticFeedback.heavyImpact();
        break;
      case HapticType.selection:
        await HapticFeedback.selectionClick();
        break;
      case HapticType.success:
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.lightImpact();
        break;
      case HapticType.warning:
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 50));
        await HapticFeedback.mediumImpact();
        break;
      case HapticType.error:
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.lightImpact();
        break;
    }
  }

  /// Vibrate on button press
  static Future<void> onButtonPress() => feedback(HapticType.medium);

  /// Vibrate on selection change
  static Future<void> onSelection() => feedback(HapticType.selection);

  /// Vibrate on success action
  static Future<void> onSuccess() => feedback(HapticType.success);

  /// Vibrate on error
  static Future<void> onError() => feedback(HapticType.error);

  /// Vibrate on warning
  static Future<void> onWarning() => feedback(HapticType.warning);
}

/// Haptic button wrapper widget
class HapticButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final HapticType hapticType;
  final BorderRadius? borderRadius;

  const HapticButton({
    super.key,
    required this.child,
    required this.onTap,
    this.hapticType = HapticType.medium,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await HapticService.feedback(hapticType);
        onTap();
      },
      borderRadius:
          borderRadius ?? BorderRadius.circular(DesignTokens.radiusMD),
      child: child,
    );
  }
}

/// Haptic icon button
class HapticIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final HapticType hapticType;
  final double size;
  final Color? color;
  final String? tooltip;

  const HapticIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.hapticType = HapticType.light,
    this.size = DesignTokens.iconMD,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      icon: Icon(icon, size: size),
      color: color,
      onPressed: () async {
        await HapticService.feedback(hapticType);
        onPressed();
      },
    );

    if (tooltip != null) {
      return Tooltip(
        message: tooltip!,
        child: button,
      );
    }

    return button;
  }
}

/// Haptic card widget
class HapticCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? color;
  final List<BoxShadow>? boxShadow;
  final double borderRadius;
  final HapticType hapticType;

  const HapticCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.color,
    this.boxShadow,
    this.borderRadius = DesignTokens.radiusMD,
    this.hapticType = HapticType.light,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow ?? DesignTokens.elevationMD,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap != null
              ? () async {
                  await HapticService.feedback(hapticType);
                  onTap!();
                }
              : null,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(DesignTokens.space4),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Haptic switch
class HapticSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const HapticSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: (newValue) async {
        await HapticService.feedback(HapticType.selection);
        onChanged(newValue);
      },
    );
  }
}

/// Haptic checkbox
class HapticCheckbox extends StatelessWidget {
  final bool? value;
  final ValueChanged<bool?>? onChanged;

  const HapticCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      value: value,
      onChanged: onChanged != null
          ? (newValue) async {
              await HapticService.feedback(HapticType.selection);
              onChanged!(newValue);
            }
          : null,
    );
  }
}

/// Haptic radio button
class HapticRadio<T> extends StatelessWidget {
  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;

  const HapticRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Radio<T>(
      value: value,
      groupValue: groupValue,
      onChanged: onChanged != null
          ? (newValue) async {
              await HapticService.feedback(HapticType.selection);
              onChanged!(newValue);
            }
          : null,
    );
  }
}

/// Haptic slider
class HapticSlider extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int? divisions;

  const HapticSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
  });

  @override
  State<HapticSlider> createState() => _HapticSliderState();
}

class _HapticSliderState extends State<HapticSlider> {
  double _lastValue = 0.0;

  @override
  Widget build(BuildContext context) {
    return Slider(
      value: widget.value,
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      onChanged: (newValue) {
        // Only trigger haptic when value changes significantly
        if ((newValue - _lastValue).abs() >
            (widget.max - widget.min) / (widget.divisions ?? 100)) {
          HapticService.feedback(HapticType.selection);
          setState(() {
            _lastValue = newValue;
          });
        }
        widget.onChanged(newValue);
      },
      onChangeEnd: (finalValue) {
        HapticService.feedback(HapticType.light);
      },
    );
  }
}

/// Haptic list tile
class HapticListTile extends StatelessWidget {
  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final HapticType hapticType;

  const HapticListTile({
    super.key,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.hapticType = HapticType.light,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap != null
          ? () async {
              await HapticService.feedback(hapticType);
              onTap!();
            }
          : null,
    );
  }
}

/// Haptic dismissible
class HapticDismissible extends StatelessWidget {
  final Widget child;
  final DismissDirectionCallback onDismissed;
  final ConfirmDismissCallback? confirmDismiss;
  final Widget? background;
  final Widget? secondaryBackground;

  const HapticDismissible({
    super.key,
    required this.child,
    required this.onDismissed,
    this.confirmDismiss,
    this.background,
    this.secondaryBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(child.toString()),
      onDismissed: (direction) async {
        await HapticService.feedback(HapticType.medium);
        onDismissed(direction);
      },
      confirmDismiss: confirmDismiss,
      background: background,
      secondaryBackground: secondaryBackground,
      child: child,
    );
  }
}

/// Haptic tab controller wrapper
class HapticTabController {
  final TabController controller;

  HapticTabController(this.controller) {
    controller.addListener(_onTabChange);
  }

  int _lastIndex = 0;

  void _onTabChange() {
    if (controller.index != _lastIndex) {
      HapticService.feedback(HapticType.selection);
      _lastIndex = controller.index;
    }
  }

  void dispose() {
    controller.removeListener(_onTabChange);
  }
}

/// Extension on BuildContext for easy haptic access
extension HapticContextExtension on BuildContext {
  /// Trigger haptic feedback
  Future<void> haptic(HapticType type) => HapticService.feedback(type);

  /// Button press haptic
  Future<void> hapticPress() => HapticService.onButtonPress();

  /// Selection haptic
  Future<void> hapticSelect() => HapticService.onSelection();

  /// Success haptic
  Future<void> hapticSuccess() => HapticService.onSuccess();

  /// Error haptic
  Future<void> hapticError() => HapticService.onError();

  /// Warning haptic
  Future<void> hapticWarning() => HapticService.onWarning();
}
