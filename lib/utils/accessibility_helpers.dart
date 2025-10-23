import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../theme/flaire_design_system.dart';

/// Accessibility Helpers for FLAIRE
///
/// Provides utilities to ensure WCAG 2.1 AA compliance:
/// - Semantic labels for screen readers
/// - Touch target enforcement (44x44 dp minimum)
/// - Focus indicators
/// - Keyboard navigation support
/// - Reduce motion support

class FlaireAccessibility {
  /// Wrap any widget to ensure minimum touch target size
  /// WCAG 2.1 Level AA requires 44x44 dp minimum
  static Widget ensureTouchTarget({
    required Widget child,
    double minWidth = FlaireTouchTargets.comfortable,
    double minHeight = FlaireTouchTargets.comfortable,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        minHeight: minHeight,
      ),
      child: child,
    );
  }

  /// Add semantic label to icon-only buttons
  /// Required for screen reader users
  static Widget labelIconButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    String? hint,
    bool enabled = true,
    Color? color,
    double size = FlaireIconSizes.md,
    EdgeInsets padding = const EdgeInsets.all(8.0),
  }) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      enabled: enabled,
      child: IconButton(
        icon: Icon(icon, size: size),
        onPressed: enabled ? onPressed : null,
        color: color,
        padding: padding,
        constraints: BoxConstraints(
          minWidth: FlaireTouchTargets.comfortable,
          minHeight: FlaireTouchTargets.comfortable,
        ),
      ),
    );
  }

  /// Create a focusable widget with visible focus indicator
  /// Important for keyboard navigation
  static Widget focusable({
    required Widget child,
    required VoidCallback onTap,
    FocusNode? focusNode,
    bool autofocus = false,
    String? semanticLabel,
    String? semanticHint,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      button: true,
      child: FocusableActionDetector(
        focusNode: focusNode,
        autofocus: autofocus,
        onShowFocusHighlight: (focused) {},
        child: Builder(
          builder: (context) {
            final focusNode = Focus.of(context);
            final isFocused = focusNode.hasFocus;

            return GestureDetector(
              onTap: onTap,
              child: Container(
                decoration: isFocused
                    ? BoxDecoration(
                        border: Border.all(
                          color: FlaireColors.primary,
                          width: 2,
                        ),
                        borderRadius: FlaireBorderRadius.mdRadius,
                      )
                    : null,
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }

  /// Wrap image with semantic description for screen readers
  static Widget semanticImage({
    required Widget image,
    required String description,
    bool isDecorative = false,
  }) {
    if (isDecorative) {
      return ExcludeSemantics(child: image);
    }

    return Semantics(
      label: description,
      image: true,
      child: image,
    );
  }

  /// Create accessible form field
  static Widget formField({
    required String label,
    required Widget field,
    String? hint,
    String? error,
    bool required = false,
  }) {
    return Semantics(
      label: label,
      hint: hint ?? (required ? 'Required field' : null),
      textField: true,
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label + (required ? ' *' : ''),
              style: FlaireTypography.labelMedium,
            ),
            const SizedBox(height: 8),
            field,
            if (error != null) ...[
              const SizedBox(height: 4),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: FlaireTypography.bodySmall.copyWith(
                    color: FlaireColors.error,
                  ),
                ),
              ),
            ],
            if (hint != null && error == null) ...[
              const SizedBox(height: 4),
              Text(
                hint,
                style: FlaireTypography.bodySmall.copyWith(
                  color: FlaireColors.neutral500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Announce message to screen reader users
  /// Useful for success/error messages
  static void announce(BuildContext context, String message) {
    SemanticsService.announce(message, TextDirection.ltr);
  }

  /// Create accessible heading
  /// Screen readers can navigate by headings
  static Widget heading({
    required String text,
    required TextStyle style,
    int level = 1, // H1 = 1, H2 = 2, etc.
  }) {
    return Semantics(
      header: true,
      child: Text(text, style: style),
    );
  }

  /// Create accessible list
  /// Announces total items to screen reader
  static Widget list({
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    String? listLabel,
  }) {
    return Semantics(
      label: listLabel ?? 'List with $itemCount items',
      child: ListView.builder(
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      ),
    );
  }

  /// Check if reduce motion is enabled
  /// Use this to disable animations for users who prefer reduced motion
  static bool shouldReduceMotion(BuildContext context) {
    return MediaQuery.of(context).disableAnimations;
  }

  /// Get appropriate animation duration based on reduce motion setting
  static Duration getAnimationDuration(
    BuildContext context, {
    Duration normal = FlaireAnimations.normal,
    Duration reduced = const Duration(milliseconds: 50),
  }) {
    return shouldReduceMotion(context) ? reduced : normal;
  }

  /// Create accessible button with minimum touch target
  static Widget button({
    required Widget child,
    required VoidCallback? onPressed,
    String? semanticLabel,
    String? semanticHint,
    bool isPrimary = false,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      button: true,
      enabled: onPressed != null,
      child: SizedBox(
        height: FlaireTouchTargets.comfortable,
        child: isPrimary
            ? ElevatedButton(
                onPressed: onPressed,
                child: child,
              )
            : TextButton(
                onPressed: onPressed,
                child: child,
              ),
      ),
    );
  }

  /// Create accessible card with tap feedback
  static Widget interactiveCard({
    required Widget child,
    required VoidCallback onTap,
    String? semanticLabel,
    String? semanticHint,
    EdgeInsets? padding,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      button: true,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: FlaireBorderRadius.lgRadius,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: FlaireTouchTargets.comfortable,
            ),
            child: Padding(
              padding: padding ?? EdgeInsets.all(FlaireSpacing.md),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  /// Create accessible toggle switch
  static Widget toggle({
    required bool value,
    required ValueChanged<bool> onChanged,
    required String label,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      toggled: value,
      child: SwitchListTile(
        title: Text(label),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  /// Create accessible checkbox
  static Widget checkbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    required String label,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      checked: value,
      child: CheckboxListTile(
        title: Text(label),
        value: value,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  /// Create accessible radio button
  static Widget radio<T>({
    required T value,
    required T groupValue,
    required ValueChanged<T?> onChanged,
    required String label,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      selected: value == groupValue,
      child: RadioListTile<T>(
        title: Text(label),
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
      ),
    );
  }

  /// Create accessible loading indicator with message
  static Widget loading({
    String message = 'Loading',
    bool showSpinner = true,
  }) {
    return Semantics(
      liveRegion: true,
      label: message,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showSpinner) const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(message, style: FlaireTypography.bodyMedium),
          ],
        ),
      ),
    );
  }

  /// Create accessible empty state
  static Widget emptyState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Semantics(
      label: '$title. $message',
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: FlaireColors.neutral400),
            const SizedBox(height: 16),
            heading(text: title, style: FlaireTypography.h5, level: 2),
            const SizedBox(height: 8),
            Text(
              message,
              style: FlaireTypography.bodyMedium.copyWith(
                color: FlaireColors.neutral500,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 24),
              action,
            ],
          ],
        ),
      ),
    );
  }

  /// Create accessible dialog
  static Future<T?> showAccessibleDialog<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    List<Widget>? actions,
  }) {
    return showDialog<T>(
      context: context,
      builder: (context) => Semantics(
        namesRoute: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: title,
        child: AlertDialog(
          title: heading(text: title, style: FlaireTypography.h5, level: 1),
          content: content,
          actions: actions,
        ),
      ),
    );
  }

  /// Create accessible bottom sheet
  static Future<T?> showAccessibleBottomSheet<T>({
    required BuildContext context,
    required String title,
    required Widget content,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      builder: (context) => Semantics(
        namesRoute: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: title,
        child: Container(
          padding: EdgeInsets.all(FlaireSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(text: title, style: FlaireTypography.h5, level: 1),
              const SizedBox(height: 16),
              content,
            ],
          ),
        ),
      ),
    );
  }

  /// Validate color contrast ratio (WCAG AA requires 4.5:1 for normal text)
  static bool meetsContrastRequirement(
    Color foreground,
    Color background, {
    double minimumRatio = 4.5,
  }) {
    final fgLuminance = foreground.computeLuminance();
    final bgLuminance = background.computeLuminance();

    final lighter = fgLuminance > bgLuminance ? fgLuminance : bgLuminance;
    final darker = fgLuminance > bgLuminance ? bgLuminance : fgLuminance;

    final ratio = (lighter + 0.05) / (darker + 0.05);
    return ratio >= minimumRatio;
  }
}

/// Extension for easy accessibility checks
extension AccessibilityContext on BuildContext {
  bool get reduceMotion => MediaQuery.of(this).disableAnimations;

  bool get accessibleNavigation => MediaQuery.of(this).accessibleNavigation;

  bool get boldText => MediaQuery.of(this).boldText;

  double get textScaleFactor => MediaQuery.of(this).textScaleFactor;
}
