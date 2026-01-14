import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Badge Component System
/// Beautiful badges for status indicators, notifications, and tags
class FlaireBadge extends StatelessWidget {
  const FlaireBadge({
    super.key,
    required this.label,
    this.variant = FlaireBadgeVariant.primary,
    this.size = FlaireBadgeSize.medium,
    this.icon,
    this.onRemove,
  });

  final String label;
  final FlaireBadgeVariant variant;
  final FlaireBadgeSize size;
  final IconData? icon;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: _getPadding(),
      decoration: _getDecoration(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: _getIconSize(),
              color: _getContentColor(),
            ),
            SizedBox(width: _getSpacing()),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: _getFontSize(),
              fontWeight: DesignTokens.fontWeightSemibold,
              color: _getContentColor(),
            ),
          ),
          if (onRemove != null) ...[
            SizedBox(width: _getSpacing()),
            GestureDetector(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: _getIconSize(),
                color: _getContentColor(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case FlaireBadgeSize.small:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceSm,
          vertical: DesignTokens.spaceXs,
        );
      case FlaireBadgeSize.medium:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceMd,
          vertical: DesignTokens.spaceSm,
        );
      case FlaireBadgeSize.large:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceBase,
          vertical: DesignTokens.spaceMd,
        );
    }
  }

  double _getFontSize() {
    switch (size) {
      case FlaireBadgeSize.small:
        return DesignTokens.fontSizeXs;
      case FlaireBadgeSize.medium:
        return DesignTokens.fontSizeSm;
      case FlaireBadgeSize.large:
        return DesignTokens.fontSizeBase;
    }
  }

  double _getIconSize() {
    switch (size) {
      case FlaireBadgeSize.small:
        return 12;
      case FlaireBadgeSize.medium:
        return 14;
      case FlaireBadgeSize.large:
        return 16;
    }
  }

  double _getSpacing() {
    switch (size) {
      case FlaireBadgeSize.small:
        return DesignTokens.spaceXs;
      case FlaireBadgeSize.medium:
        return DesignTokens.spaceSm;
      case FlaireBadgeSize.large:
        return DesignTokens.spaceSm;
    }
  }

  BoxDecoration _getDecoration() {
    return BoxDecoration(
      color: _getBackgroundColor(),
      borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
    );
  }

  Color _getBackgroundColor() {
    switch (variant) {
      case FlaireBadgeVariant.primary:
        return DesignTokens.primaryBase;
      case FlaireBadgeVariant.secondary:
        return DesignTokens.secondaryBase;
      case FlaireBadgeVariant.success:
        return DesignTokens.successBase;
      case FlaireBadgeVariant.warning:
        return DesignTokens.warningBase;
      case FlaireBadgeVariant.error:
        return DesignTokens.errorBase;
      case FlaireBadgeVariant.info:
        return DesignTokens.infoBase;
      case FlaireBadgeVariant.neutral:
        return DesignTokens.neutral600;
      case FlaireBadgeVariant.primaryLight:
        return DesignTokens.primaryLight.withValues(alpha: 0.2);
      case FlaireBadgeVariant.successLight:
        return DesignTokens.successLight.withValues(alpha: 0.2);
      case FlaireBadgeVariant.warningLight:
        return DesignTokens.warningLight.withValues(alpha: 0.2);
      case FlaireBadgeVariant.errorLight:
        return DesignTokens.errorLight.withValues(alpha: 0.2);
      case FlaireBadgeVariant.infoLight:
        return DesignTokens.infoLight.withValues(alpha: 0.2);
    }
  }

  Color _getContentColor() {
    switch (variant) {
      case FlaireBadgeVariant.primary:
      case FlaireBadgeVariant.secondary:
      case FlaireBadgeVariant.success:
      case FlaireBadgeVariant.warning:
      case FlaireBadgeVariant.error:
      case FlaireBadgeVariant.info:
      case FlaireBadgeVariant.neutral:
        return Colors.white;
      case FlaireBadgeVariant.primaryLight:
        return DesignTokens.primaryDark;
      case FlaireBadgeVariant.successLight:
        return DesignTokens.successDark;
      case FlaireBadgeVariant.warningLight:
        return DesignTokens.warningDark;
      case FlaireBadgeVariant.errorLight:
        return DesignTokens.errorDark;
      case FlaireBadgeVariant.infoLight:
        return DesignTokens.infoDark;
    }
  }
}

enum FlaireBadgeVariant {
  primary,
  secondary,
  success,
  warning,
  error,
  info,
  neutral,
  primaryLight,
  successLight,
  warningLight,
  errorLight,
  infoLight,
}

enum FlaireBadgeSize {
  small,
  medium,
  large,
}

/// Notification Badge (Dot or Count)
class FlaireNotificationBadge extends StatelessWidget {
  const FlaireNotificationBadge({
    super.key,
    this.count,
    this.showDot = false,
    this.variant = FlaireNotificationBadgeVariant.error,
    this.position = FlaireNotificationBadgePosition.topRight,
    required this.child,
  });

  final int? count;
  final bool showDot;
  final FlaireNotificationBadgeVariant variant;
  final FlaireNotificationBadgePosition position;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!showDot && (count == null || count == 0)) {
      return child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: position == FlaireNotificationBadgePosition.topRight ||
                  position == FlaireNotificationBadgePosition.topLeft
              ? -4
              : null,
          bottom: position == FlaireNotificationBadgePosition.bottomRight ||
                  position == FlaireNotificationBadgePosition.bottomLeft
              ? -4
              : null,
          right: position == FlaireNotificationBadgePosition.topRight ||
                  position == FlaireNotificationBadgePosition.bottomRight
              ? -4
              : null,
          left: position == FlaireNotificationBadgePosition.topLeft ||
                  position == FlaireNotificationBadgePosition.bottomLeft
              ? -4
              : null,
          child: showDot
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _getColor(),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getColor(),
                    borderRadius:
                        BorderRadius.circular(DesignTokens.radiusFull),
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    count! > 99 ? '99+' : count.toString(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: DesignTokens.fontWeightBold,
                      color: Colors.white,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
        ),
      ],
    );
  }

  Color _getColor() {
    switch (variant) {
      case FlaireNotificationBadgeVariant.primary:
        return DesignTokens.primaryBase;
      case FlaireNotificationBadgeVariant.success:
        return DesignTokens.successBase;
      case FlaireNotificationBadgeVariant.warning:
        return DesignTokens.warningBase;
      case FlaireNotificationBadgeVariant.error:
        return DesignTokens.errorBase;
      case FlaireNotificationBadgeVariant.info:
        return DesignTokens.infoBase;
    }
  }
}

enum FlaireNotificationBadgeVariant {
  primary,
  success,
  warning,
  error,
  info,
}

enum FlaireNotificationBadgePosition {
  topRight,
  topLeft,
  bottomRight,
  bottomLeft,
}

/// Status Dot
class FlaireStatusDot extends StatelessWidget {
  const FlaireStatusDot({
    super.key,
    required this.status,
    this.size = 8.0,
    this.animate = false,
  });

  final FlaireStatusDotStatus status;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _getColor(),
        shape: BoxShape.circle,
        boxShadow: animate
            ? [
                BoxShadow(
                  color: _getColor().withValues(alpha: 0.5),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }

  Color _getColor() {
    switch (status) {
      case FlaireStatusDotStatus.online:
        return DesignTokens.successBase;
      case FlaireStatusDotStatus.offline:
        return DesignTokens.neutral400;
      case FlaireStatusDotStatus.away:
        return DesignTokens.warningBase;
      case FlaireStatusDotStatus.busy:
        return DesignTokens.errorBase;
    }
  }
}

enum FlaireStatusDotStatus {
  online,
  offline,
  away,
  busy,
}

/// Tag (Removable Badge)
class FlaireTag extends StatefulWidget {
  const FlaireTag({
    super.key,
    required this.label,
    required this.onRemove,
    this.variant = FlaireTagVariant.default_,
    this.icon,
  });

  final String label;
  final VoidCallback onRemove;
  final FlaireTagVariant variant;
  final IconData? icon;

  @override
  State<FlaireTag> createState() => _FlaireTagState();
}

class _FlaireTagState extends State<FlaireTag>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: DesignTokens.durationNormal,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.8).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleRemove() {
    _controller.forward().then((_) {
      widget.onRemove();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DesignTokens.spaceMd,
            vertical: DesignTokens.spaceSm,
          ),
          decoration: BoxDecoration(
            color: _getBackgroundColor(),
            borderRadius: BorderRadius.circular(DesignTokens.radiusMd),
            border: Border.all(
              color: _getBorderColor(),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 14,
                  color: _getContentColor(),
                ),
                const SizedBox(width: DesignTokens.spaceXs),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: DesignTokens.fontSizeSm,
                  fontWeight: DesignTokens.fontWeightMedium,
                  color: _getContentColor(),
                ),
              ),
              const SizedBox(width: DesignTokens.spaceSm),
              GestureDetector(
                onTap: _handleRemove,
                child: Icon(
                  Icons.close,
                  size: 14,
                  color: _getContentColor(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (widget.variant) {
      case FlaireTagVariant.default_:
        return DesignTokens.neutral100;
      case FlaireTagVariant.primary:
        return DesignTokens.primaryLight.withValues(alpha: 0.1);
      case FlaireTagVariant.success:
        return DesignTokens.successLight.withValues(alpha: 0.1);
      case FlaireTagVariant.warning:
        return DesignTokens.warningLight.withValues(alpha: 0.1);
      case FlaireTagVariant.error:
        return DesignTokens.errorLight.withValues(alpha: 0.1);
    }
  }

  Color _getBorderColor() {
    switch (widget.variant) {
      case FlaireTagVariant.default_:
        return DesignTokens.neutral300;
      case FlaireTagVariant.primary:
        return DesignTokens.primaryLight;
      case FlaireTagVariant.success:
        return DesignTokens.successLight;
      case FlaireTagVariant.warning:
        return DesignTokens.warningLight;
      case FlaireTagVariant.error:
        return DesignTokens.errorLight;
    }
  }

  Color _getContentColor() {
    switch (widget.variant) {
      case FlaireTagVariant.default_:
        return DesignTokens.neutral700;
      case FlaireTagVariant.primary:
        return DesignTokens.primaryDark;
      case FlaireTagVariant.success:
        return DesignTokens.successDark;
      case FlaireTagVariant.warning:
        return DesignTokens.warningDark;
      case FlaireTagVariant.error:
        return DesignTokens.errorDark;
    }
  }
}

enum FlaireTagVariant {
  default_,
  primary,
  success,
  warning,
  error,
}
