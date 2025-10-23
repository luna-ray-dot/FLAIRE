import 'dart:ui';
import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';
import 'flaire_button.dart';

/// FLAIRE Modal & Dialog Component System
/// Beautiful modals, dialogs, and bottom sheets with animations

/// Show a FLAIRE modal dialog
Future<T?> showFlaireDialog<T>({
  required BuildContext context,
  required Widget child,
  bool barrierDismissible = true,
  Color? barrierColor,
  bool useBlur = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? Colors.black54,
    builder: (context) => BackdropFilter(
      filter: useBlur
          ? ImageFilter.blur(sigmaX: 10, sigmaY: 10)
          : ImageFilter.blur(),
      child: child,
    ),
  );
}

/// Alert Dialog - Simple message with actions
class FlaireAlertDialog extends StatelessWidget {
  const FlaireAlertDialog({
    super.key,
    required this.title,
    required this.content,
    this.icon,
    this.iconColor,
    this.iconGradient,
    this.actions,
    this.variant = FlaireDialogVariant.default_,
  });

  final String title;
  final String content;
  final IconData? icon;
  final Color? iconColor;
  final Gradient? iconGradient;
  final List<Widget>? actions;
  final FlaireDialogVariant variant;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: FlaireDialogContainer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            if (icon != null)
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: iconGradient ?? _getVariantGradient(),
                  color: iconColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: Colors.white,
                ),
              ),
            if (icon != null) const SizedBox(height: DesignTokens.spaceBase),
            // Title
            Text(
              title,
              style: const TextStyle(
                fontSize: DesignTokens.fontSizeXl,
                fontWeight: DesignTokens.fontWeightBold,
                color: DesignTokens.neutral900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignTokens.spaceMd),
            // Content
            Text(
              content,
              style: const TextStyle(
                fontSize: DesignTokens.fontSizeBase,
                fontWeight: DesignTokens.fontWeightRegular,
                color: DesignTokens.neutral600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            // Actions
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: DesignTokens.spaceLg),
              Row(
                children: actions!
                    .expand((action) => [
                          Expanded(child: action),
                          if (action != actions!.last)
                            const SizedBox(width: DesignTokens.spaceMd),
                        ])
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Gradient _getVariantGradient() {
    switch (variant) {
      case FlaireDialogVariant.default_:
        return DesignTokens.primaryGradient;
      case FlaireDialogVariant.success:
        return DesignTokens.successGradient;
      case FlaireDialogVariant.warning:
        return DesignTokens.warningGradient;
      case FlaireDialogVariant.error:
        return DesignTokens.errorGradient;
      case FlaireDialogVariant.info:
        return DesignTokens.infoGradient;
    }
  }
}

/// Confirm Dialog - Yes/No confirmation
class FlaireConfirmDialog extends StatelessWidget {
  const FlaireConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    required this.onConfirm,
    this.onCancel,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.icon,
    this.variant = FlaireDialogVariant.default_,
    this.isDestructive = false,
  });

  final String title;
  final String content;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final String confirmText;
  final String cancelText;
  final IconData? icon;
  final FlaireDialogVariant variant;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return FlaireAlertDialog(
      title: title,
      content: content,
      icon: icon,
      variant: variant,
      iconGradient: isDestructive ? DesignTokens.errorGradient : null,
      actions: [
        FlaireButton(
          onPressed: () {
            Navigator.of(context).pop();
            onCancel?.call();
          },
          variant: FlaireButtonVariant.ghost,
          child: Text(cancelText),
        ),
        FlaireButton(
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm();
          },
          variant: isDestructive
              ? FlaireButtonVariant.danger
              : FlaireButtonVariant.primary,
          child: Text(confirmText),
        ),
      ],
    );
  }
}

/// Custom Dialog Container with animation
class FlaireDialogContainer extends StatefulWidget {
  const FlaireDialogContainer({
    super.key,
    required this.child,
    this.width,
    this.padding,
  });

  final Widget child;
  final double? width;
  final EdgeInsets? padding;

  @override
  State<FlaireDialogContainer> createState() => _FlaireDialogContainerState();
}

class _FlaireDialogContainerState extends State<FlaireDialogContainer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: DesignTokens.durationNormal,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: DesignTokens.curveEaseOut,
      ),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: DesignTokens.curveEaseOut,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: widget.width ?? 400,
          padding: widget.padding ?? const EdgeInsets.all(DesignTokens.spaceLg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DesignTokens.radius2xl),
            boxShadow: DesignTokens.shadowXl,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Custom Dialog with custom content
class FlaireCustomDialog extends StatelessWidget {
  const FlaireCustomDialog({
    super.key,
    this.title,
    required this.child,
    this.actions,
    this.width,
    this.showCloseButton = true,
  });

  final String? title;
  final Widget child;
  final List<Widget>? actions;
  final double? width;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: FlaireDialogContainer(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            if (title != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: const TextStyle(
                        fontSize: DesignTokens.fontSizeXl,
                        fontWeight: DesignTokens.fontWeightBold,
                        color: DesignTokens.neutral900,
                      ),
                    ),
                  ),
                  if (showCloseButton)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            if (title != null) const SizedBox(height: DesignTokens.spaceBase),
            // Content
            child,
            // Actions
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: DesignTokens.spaceLg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!
                    .expand((action) => [
                          action,
                          if (action != actions!.last)
                            const SizedBox(width: DesignTokens.spaceMd),
                        ])
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottom Sheet with drag handle
class FlaireBottomSheet extends StatefulWidget {
  const FlaireBottomSheet({
    super.key,
    this.title,
    required this.child,
    this.initialChildSize = 0.5,
    this.minChildSize = 0.25,
    this.maxChildSize = 0.95,
    this.showDragHandle = true,
  });

  final String? title;
  final Widget child;
  final double initialChildSize;
  final double minChildSize;
  final double maxChildSize;
  final bool showDragHandle;

  @override
  State<FlaireBottomSheet> createState() => _FlaireBottomSheetState();
}

class _FlaireBottomSheetState extends State<FlaireBottomSheet> {
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: widget.initialChildSize,
      minChildSize: widget.minChildSize,
      maxChildSize: widget.maxChildSize,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(DesignTokens.radius3xl),
              topRight: Radius.circular(DesignTokens.radius3xl),
            ),
            boxShadow: DesignTokens.shadowXl,
          ),
          child: Column(
            children: [
              // Drag handle
              if (widget.showDragHandle)
                Padding(
                  padding: const EdgeInsets.only(top: DesignTokens.spaceMd),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DesignTokens.neutral300,
                      borderRadius:
                          BorderRadius.circular(DesignTokens.radiusFull),
                    ),
                  ),
                ),
              // Title
              if (widget.title != null)
                Padding(
                  padding: const EdgeInsets.all(DesignTokens.spaceBase),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.title!,
                        style: const TextStyle(
                          fontSize: DesignTokens.fontSizeXl,
                          fontWeight: DesignTokens.fontWeightBold,
                          color: DesignTokens.neutral900,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(DesignTokens.spaceBase),
                  children: [widget.child],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Show a bottom sheet
Future<T?> showFlaireBottomSheet<T>({
  required BuildContext context,
  String? title,
  required Widget child,
  double initialChildSize = 0.5,
  double minChildSize = 0.25,
  double maxChildSize = 0.95,
  bool showDragHandle = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    builder: (context) => FlaireBottomSheet(
      title: title,
      initialChildSize: initialChildSize,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
      showDragHandle: showDragHandle,
      child: child,
    ),
  );
}

/// Action Sheet - iOS style action picker
class FlaireActionSheet extends StatelessWidget {
  const FlaireActionSheet({
    super.key,
    this.title,
    this.message,
    required this.actions,
    this.cancelAction,
  });

  final String? title;
  final String? message;
  final List<FlaireActionSheetItem> actions;
  final FlaireActionSheetItem? cancelAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(DesignTokens.radius3xl),
          topRight: Radius.circular(DesignTokens.radius3xl),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: DesignTokens.spaceMd),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DesignTokens.neutral300,
                  borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
                ),
              ),
            ),
            // Title and message
            if (title != null || message != null)
              Padding(
                padding: const EdgeInsets.all(DesignTokens.spaceBase),
                child: Column(
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: const TextStyle(
                          fontSize: DesignTokens.fontSizeLg,
                          fontWeight: DesignTokens.fontWeightBold,
                          color: DesignTokens.neutral900,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    if (title != null && message != null)
                      const SizedBox(height: DesignTokens.spaceSm),
                    if (message != null)
                      Text(
                        message!,
                        style: const TextStyle(
                          fontSize: DesignTokens.fontSizeBase,
                          fontWeight: DesignTokens.fontWeightRegular,
                          color: DesignTokens.neutral600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            // Actions
            ...actions.map((action) => _ActionSheetButton(action: action)),
            // Cancel action
            if (cancelAction != null) ...[
              const SizedBox(height: DesignTokens.spaceSm),
              Container(
                height: 8,
                color: DesignTokens.neutral100,
              ),
              _ActionSheetButton(action: cancelAction!),
            ],
            const SizedBox(height: DesignTokens.spaceSm),
          ],
        ),
      ),
    );
  }
}

/// Action sheet button
class _ActionSheetButton extends StatelessWidget {
  const _ActionSheetButton({required this.action});

  final FlaireActionSheetItem action;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        action.onPressed();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceBase,
          vertical: DesignTokens.spaceBase,
        ),
        child: Row(
          children: [
            if (action.icon != null) ...[
              Icon(
                action.icon,
                size: DesignTokens.iconBase,
                color: action.isDestructive
                    ? DesignTokens.errorBase
                    : DesignTokens.neutral700,
              ),
              const SizedBox(width: DesignTokens.spaceMd),
            ],
            Expanded(
              child: Text(
                action.label,
                style: TextStyle(
                  fontSize: DesignTokens.fontSizeBase,
                  fontWeight: action.isDefault
                      ? DesignTokens.fontWeightSemibold
                      : DesignTokens.fontWeightRegular,
                  color: action.isDestructive
                      ? DesignTokens.errorBase
                      : DesignTokens.neutral900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Action sheet item
class FlaireActionSheetItem {
  const FlaireActionSheetItem({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isDestructive = false,
    this.isDefault = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isDestructive;
  final bool isDefault;
}

/// Show action sheet
Future<T?> showFlaireActionSheet<T>({
  required BuildContext context,
  String? title,
  String? message,
  required List<FlaireActionSheetItem> actions,
  FlaireActionSheetItem? cancelAction,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => FlaireActionSheet(
      title: title,
      message: message,
      actions: actions,
      cancelAction: cancelAction ??
          FlaireActionSheetItem(
            label: 'Cancel',
            onPressed: () {},
          ),
    ),
  );
}

/// Full Screen Dialog
class FlaireFullScreenDialog extends StatelessWidget {
  const FlaireFullScreenDialog({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.showCloseButton = true,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: showCloseButton
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: actions,
        elevation: 0,
      ),
      body: child,
    );
  }
}

/// Show full screen dialog
Future<T?> showFlaireFullScreenDialog<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  List<Widget>? actions,
  bool showCloseButton = true,
}) {
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => FlaireFullScreenDialog(
        title: title,
        actions: actions,
        showCloseButton: showCloseButton,
        child: child,
      ),
    ),
  );
}

enum FlaireDialogVariant {
  default_,
  success,
  warning,
  error,
  info,
}
