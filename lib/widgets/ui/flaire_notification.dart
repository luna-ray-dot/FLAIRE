import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Notification Component System
/// Beautiful toasts, snackbars, and banners

/// Toast Notification - Auto-dismiss floating message
class FlaireToast extends StatefulWidget {
  const FlaireToast({
    super.key,
    required this.message,
    this.variant = FlaireToastVariant.info,
    this.icon,
    this.action,
    this.duration = const Duration(seconds: 3),
  });

  final String message;
  final FlaireToastVariant variant;
  final IconData? icon;
  final FlaireToastAction? action;
  final Duration duration;

  @override
  State<FlaireToast> createState() => _FlaireToastState();
}

class _FlaireToastState extends State<FlaireToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: DesignTokens.durationNormal,
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: DesignTokens.curveEaseOut,
    ));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: DesignTokens.curveEaseOut,
      ),
    );

    _controller.forward();

    // Auto dismiss
    Future.delayed(widget.duration, () {
      if (mounted) {
        _controller.reverse().then((_) {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.all(DesignTokens.spaceBase),
            padding: const EdgeInsets.all(DesignTokens.spaceBase),
            decoration: BoxDecoration(
              color: _getBackgroundColor(),
              borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
              boxShadow: DesignTokens.shadowLg,
            ),
            child: Row(
              children: [
                // Icon
                Icon(
                  widget.icon ?? _getDefaultIcon(),
                  color: Colors.white,
                  size: DesignTokens.iconBase,
                ),
                const SizedBox(width: DesignTokens.spaceMd),
                // Message
                Expanded(
                  child: Text(
                    widget.message,
                    style: const TextStyle(
                      fontSize: DesignTokens.fontSizeBase,
                      fontWeight: DesignTokens.fontWeightMedium,
                      color: Colors.white,
                    ),
                  ),
                ),
                // Action
                if (widget.action != null) ...[
                  const SizedBox(width: DesignTokens.spaceMd),
                  TextButton(
                    onPressed: () {
                      widget.action!.onPressed();
                      Navigator.of(context).pop();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      widget.action!.label,
                      style: const TextStyle(
                        fontSize: DesignTokens.fontSizeSm,
                        fontWeight: DesignTokens.fontWeightBold,
                      ),
                    ),
                  ),
                ],
                // Close button
                const SizedBox(width: DesignTokens.spaceSm),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: DesignTokens.iconSm,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (widget.variant) {
      case FlaireToastVariant.success:
        return DesignTokens.successBase;
      case FlaireToastVariant.warning:
        return DesignTokens.warningBase;
      case FlaireToastVariant.error:
        return DesignTokens.errorBase;
      case FlaireToastVariant.info:
        return DesignTokens.infoBase;
    }
  }

  IconData _getDefaultIcon() {
    switch (widget.variant) {
      case FlaireToastVariant.success:
        return Icons.check_circle;
      case FlaireToastVariant.warning:
        return Icons.warning;
      case FlaireToastVariant.error:
        return Icons.error;
      case FlaireToastVariant.info:
        return Icons.info;
    }
  }
}

enum FlaireToastVariant {
  success,
  warning,
  error,
  info,
}

class FlaireToastAction {
  const FlaireToastAction({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;
}

/// Show a toast notification
void showFlaireToast(
  BuildContext context, {
  required String message,
  FlaireToastVariant variant = FlaireToastVariant.info,
  IconData? icon,
  FlaireToastAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  final overlay = Overlay.of(context);
  late OverlayEntry overlayEntry;

  overlayEntry = OverlayEntry(
    builder: (context) => Positioned(
      top: MediaQuery.of(context).padding.top,
      left: 0,
      right: 0,
      child: FlaireToast(
        message: message,
        variant: variant,
        icon: icon,
        action: action,
        duration: duration,
      ),
    ),
  );

  overlay.insert(overlayEntry);

  // Remove after duration + animation time
  Future.delayed(duration + DesignTokens.durationNormal, () {
    overlayEntry.remove();
  });
}

/// Snackbar - Bottom notification with action
class FlaireSnackbar extends StatelessWidget {
  const FlaireSnackbar({
    super.key,
    required this.message,
    this.variant = FlaireSnackbarVariant.default_,
    this.icon,
    this.action,
  });

  final String message;
  final FlaireSnackbarVariant variant;
  final IconData? icon;
  final FlaireSnackbarAction? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(DesignTokens.spaceBase),
      padding: const EdgeInsets.all(DesignTokens.spaceBase),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
        boxShadow: DesignTokens.shadowLg,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              color: _getIconColor(),
              size: DesignTokens.iconBase,
            ),
            const SizedBox(width: DesignTokens.spaceMd),
          ],
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: DesignTokens.fontSizeBase,
                fontWeight: DesignTokens.fontWeightMedium,
                color: _getTextColor(),
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: DesignTokens.spaceMd),
            TextButton(
              onPressed: action!.onPressed,
              style: TextButton.styleFrom(
                foregroundColor: _getActionColor(),
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action!.label,
                style: const TextStyle(
                  fontSize: DesignTokens.fontSizeSm,
                  fontWeight: DesignTokens.fontWeightBold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (variant) {
      case FlaireSnackbarVariant.default_:
        return DesignTokens.neutral800;
      case FlaireSnackbarVariant.success:
        return DesignTokens.successLight.withValues(alpha: 0.2);
      case FlaireSnackbarVariant.warning:
        return DesignTokens.warningLight.withValues(alpha: 0.2);
      case FlaireSnackbarVariant.error:
        return DesignTokens.errorLight.withValues(alpha: 0.2);
      case FlaireSnackbarVariant.info:
        return DesignTokens.infoLight.withValues(alpha: 0.2);
    }
  }

  Color _getTextColor() {
    switch (variant) {
      case FlaireSnackbarVariant.default_:
        return Colors.white;
      case FlaireSnackbarVariant.success:
        return DesignTokens.successDark;
      case FlaireSnackbarVariant.warning:
        return DesignTokens.warningDark;
      case FlaireSnackbarVariant.error:
        return DesignTokens.errorDark;
      case FlaireSnackbarVariant.info:
        return DesignTokens.infoDark;
    }
  }

  Color _getIconColor() {
    return _getTextColor();
  }

  Color _getActionColor() {
    switch (variant) {
      case FlaireSnackbarVariant.default_:
        return DesignTokens.primaryLight;
      case FlaireSnackbarVariant.success:
        return DesignTokens.successBase;
      case FlaireSnackbarVariant.warning:
        return DesignTokens.warningBase;
      case FlaireSnackbarVariant.error:
        return DesignTokens.errorBase;
      case FlaireSnackbarVariant.info:
        return DesignTokens.infoBase;
    }
  }
}

enum FlaireSnackbarVariant {
  default_,
  success,
  warning,
  error,
  info,
}

class FlaireSnackbarAction {
  const FlaireSnackbarAction({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;
}

/// Show a snackbar
void showFlaireSnackbar(
  BuildContext context, {
  required String message,
  FlaireSnackbarVariant variant = FlaireSnackbarVariant.default_,
  IconData? icon,
  FlaireSnackbarAction? action,
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: FlaireSnackbar(
        message: message,
        variant: variant,
        icon: icon,
        action: action,
      ),
      duration: duration,
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Banner Notification - Top persistent message
class FlaireBanner extends StatelessWidget {
  const FlaireBanner({
    super.key,
    required this.message,
    this.variant = FlaireBannerVariant.info,
    this.icon,
    this.action,
    this.onDismiss,
  });

  final String message;
  final FlaireBannerVariant variant;
  final IconData? icon;
  final FlaireBannerAction? action;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: DesignTokens.spaceBase,
        vertical: DesignTokens.spaceMd,
      ),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        border: Border(
          bottom: BorderSide(
            color: _getBorderColor(),
            width: 2,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon ?? _getDefaultIcon(),
            color: _getIconColor(),
            size: DesignTokens.iconBase,
          ),
          const SizedBox(width: DesignTokens.spaceMd),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: DesignTokens.fontSizeBase,
                fontWeight: DesignTokens.fontWeightMedium,
                color: _getTextColor(),
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: DesignTokens.spaceMd),
            TextButton(
              onPressed: action!.onPressed,
              style: TextButton.styleFrom(
                foregroundColor: _getActionColor(),
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.spaceMd,
                  vertical: DesignTokens.spaceSm,
                ),
              ),
              child: Text(
                action!.label,
                style: const TextStyle(
                  fontSize: DesignTokens.fontSizeSm,
                  fontWeight: DesignTokens.fontWeightBold,
                ),
              ),
            ),
          ],
          if (onDismiss != null) ...[
            const SizedBox(width: DesignTokens.spaceSm),
            IconButton(
              icon: Icon(
                Icons.close,
                size: DesignTokens.iconSm,
                color: _getIconColor(),
              ),
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ],
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (variant) {
      case FlaireBannerVariant.success:
        return DesignTokens.successLight.withValues(alpha: 0.1);
      case FlaireBannerVariant.warning:
        return DesignTokens.warningLight.withValues(alpha: 0.1);
      case FlaireBannerVariant.error:
        return DesignTokens.errorLight.withValues(alpha: 0.1);
      case FlaireBannerVariant.info:
        return DesignTokens.infoLight.withValues(alpha: 0.1);
    }
  }

  Color _getBorderColor() {
    switch (variant) {
      case FlaireBannerVariant.success:
        return DesignTokens.successBase;
      case FlaireBannerVariant.warning:
        return DesignTokens.warningBase;
      case FlaireBannerVariant.error:
        return DesignTokens.errorBase;
      case FlaireBannerVariant.info:
        return DesignTokens.infoBase;
    }
  }

  Color _getTextColor() {
    switch (variant) {
      case FlaireBannerVariant.success:
        return DesignTokens.successDark;
      case FlaireBannerVariant.warning:
        return DesignTokens.warningDark;
      case FlaireBannerVariant.error:
        return DesignTokens.errorDark;
      case FlaireBannerVariant.info:
        return DesignTokens.infoDark;
    }
  }

  Color _getIconColor() {
    return _getTextColor();
  }

  Color _getActionColor() {
    switch (variant) {
      case FlaireBannerVariant.success:
        return DesignTokens.successBase;
      case FlaireBannerVariant.warning:
        return DesignTokens.warningBase;
      case FlaireBannerVariant.error:
        return DesignTokens.errorBase;
      case FlaireBannerVariant.info:
        return DesignTokens.infoBase;
    }
  }

  IconData _getDefaultIcon() {
    switch (variant) {
      case FlaireBannerVariant.success:
        return Icons.check_circle_outline;
      case FlaireBannerVariant.warning:
        return Icons.warning_amber;
      case FlaireBannerVariant.error:
        return Icons.error_outline;
      case FlaireBannerVariant.info:
        return Icons.info_outline;
    }
  }
}

enum FlaireBannerVariant {
  success,
  warning,
  error,
  info,
}

class FlaireBannerAction {
  const FlaireBannerAction({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;
}

/// In-App Notification Card
class FlaireNotificationCard extends StatelessWidget {
  const FlaireNotificationCard({
    super.key,
    required this.title,
    required this.message,
    this.avatar,
    this.time,
    this.isUnread = false,
    this.onTap,
    this.onDismiss,
  });

  final String title;
  final String message;
  final Widget? avatar;
  final String? time;
  final bool isUnread;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('$title-$message'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: DesignTokens.spaceBase),
        color: DesignTokens.errorBase,
        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(DesignTokens.spaceBase),
          decoration: BoxDecoration(
            color: isUnread
                ? DesignTokens.primaryLight.withValues(alpha: 0.05)
                : Colors.white,
            border: const Border(
              bottom: BorderSide(
                color: DesignTokens.neutral200,
                width: 1,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar or icon
              if (avatar != null)
                avatar!
              else
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: DesignTokens.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications,
                    color: Colors.white,
                    size: DesignTokens.iconBase,
                  ),
                ),
              const SizedBox(width: DesignTokens.spaceMd),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: DesignTokens.fontSizeBase,
                              fontWeight: isUnread
                                  ? DesignTokens.fontWeightBold
                                  : DesignTokens.fontWeightSemibold,
                              color: DesignTokens.neutral900,
                            ),
                          ),
                        ),
                        if (time != null)
                          Text(
                            time!,
                            style: const TextStyle(
                              fontSize: DesignTokens.fontSizeXs,
                              color: DesignTokens.neutral500,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: DesignTokens.spaceXs),
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: DesignTokens.fontSizeSm,
                        color: DesignTokens.neutral600,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Unread indicator
              if (isUnread) ...[
                const SizedBox(width: DesignTokens.spaceSm),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: DesignTokens.primaryBase,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
