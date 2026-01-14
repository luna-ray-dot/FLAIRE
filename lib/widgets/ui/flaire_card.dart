import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Card Component System
/// Beautiful, versatile cards with multiple variants
class FlaireCard extends StatefulWidget {
  const FlaireCard({
    super.key,
    required this.child,
    this.variant = FlaireCardVariant.elevated,
    this.padding,
    this.gradient,
    this.onTap,
    this.borderRadius,
    this.width,
    this.height,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final FlaireCardVariant variant;
  final EdgeInsets? padding;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final double? width;
  final double? height;
  final Clip clipBehavior;

  @override
  State<FlaireCard> createState() => _FlaireCardState();
}

class _FlaireCardState extends State<FlaireCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: DesignTokens.durationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: DesignTokens.curveEaseOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = false);
      _animationController.reverse();
      widget.onTap?.call();
    }
  }

  void _handleTapCancel() {
    if (widget.onTap != null) {
      setState(() => _isPressed = false);
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isInteractive = widget.onTap != null;

    Widget content = Container(
      width: widget.width,
      height: widget.height,
      padding: widget.padding ?? const EdgeInsets.all(DesignTokens.spaceBase),
      decoration: _getDecoration(),
      clipBehavior: widget.clipBehavior,
      child: widget.child,
    );

    if (isInteractive) {
      content = GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: content,
            );
          },
        ),
      );
    }

    return content;
  }

  BoxDecoration _getDecoration() {
    final borderRadius =
        widget.borderRadius ?? BorderRadius.circular(DesignTokens.radiusXl);

    switch (widget.variant) {
      case FlaireCardVariant.elevated:
        return BoxDecoration(
          color: Colors.white,
          borderRadius: borderRadius,
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );

      case FlaireCardVariant.outlined:
        return BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: DesignTokens.neutral200,
            width: 1,
          ),
          borderRadius: borderRadius,
        );

      case FlaireCardVariant.glass:
        return DesignTokens.glassDecoration(
          color: Colors.white,
          blur: 20,
          opacity: 0.1,
          borderRadius: borderRadius,
        );

      case FlaireCardVariant.gradient:
        return BoxDecoration(
          gradient: widget.gradient ?? DesignTokens.primaryGradient,
          borderRadius: borderRadius,
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowLg,
        );
    }
  }
}

/// Card variants
enum FlaireCardVariant {
  elevated,
  outlined,
  glass,
  gradient,
}

/// Interactive Card with Hover Effect
class FlaireInteractiveCard extends StatefulWidget {
  const FlaireInteractiveCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding,
    this.gradient,
    this.showGradientBorder = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets? padding;
  final Gradient? gradient;
  final bool showGradientBorder;

  @override
  State<FlaireInteractiveCard> createState() => _FlaireInteractiveCardState();
}

class _FlaireInteractiveCardState extends State<FlaireInteractiveCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: DesignTokens.durationNormal,
          curve: DesignTokens.curveEaseOut,
          padding:
              widget.padding ?? const EdgeInsets.all(DesignTokens.spaceBase),
          decoration: widget.showGradientBorder
              ? _getGradientBorderDecoration()
              : _getSimpleDecoration(),
          transform: _isHovered
              ? (Matrix4.identity()..translate(0.0, -4.0))
              : Matrix4.identity(),
          child: widget.child,
        ),
      ),
    );
  }

  BoxDecoration _getSimpleDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(DesignTokens.radiusXl),
      boxShadow: _isHovered ? DesignTokens.shadowLg : DesignTokens.shadowMd,
    );
  }

  BoxDecoration _getGradientBorderDecoration() {
    return BoxDecoration(
      gradient: widget.gradient ?? DesignTokens.primaryGradient,
      borderRadius: BorderRadius.circular(DesignTokens.radiusXl),
      boxShadow: _isHovered ? DesignTokens.shadowLg : DesignTokens.shadowMd,
    );
  }
}

/// Stats Card with Icon
class FlaireStatsCard extends StatelessWidget {
  const FlaireStatsCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.gradient,
    this.trend,
    this.trendValue,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Gradient? gradient;
  final TrendDirection? trend;
  final String? trendValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FlaireCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Icon with gradient background
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: gradient ?? DesignTokens.primaryGradient,
                  borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: DesignTokens.iconMd,
                ),
              ),
              // Trend indicator
              if (trend != null && trendValue != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DesignTokens.spaceSm,
                    vertical: DesignTokens.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: trend == TrendDirection.up
                        ? DesignTokens.successLight.withValues(alpha: 0.2)
                        : DesignTokens.errorLight.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(DesignTokens.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        trend == TrendDirection.up
                            ? Icons.trending_up
                            : Icons.trending_down,
                        size: DesignTokens.iconXs,
                        color: trend == TrendDirection.up
                            ? DesignTokens.successBase
                            : DesignTokens.errorBase,
                      ),
                      const SizedBox(width: DesignTokens.spaceXs),
                      Text(
                        trendValue!,
                        style: TextStyle(
                          fontSize: DesignTokens.fontSizeXs,
                          fontWeight: DesignTokens.fontWeightSemibold,
                          color: trend == TrendDirection.up
                              ? DesignTokens.successBase
                              : DesignTokens.errorBase,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: DesignTokens.spaceBase),
          // Value
          Text(
            value,
            style: const TextStyle(
              fontSize: DesignTokens.fontSize3xl,
              fontWeight: DesignTokens.fontWeightBold,
              color: DesignTokens.neutral900,
            ),
          ),
          const SizedBox(height: DesignTokens.spaceXs),
          // Title
          Text(
            title,
            style: const TextStyle(
              fontSize: DesignTokens.fontSizeSm,
              fontWeight: DesignTokens.fontWeightMedium,
              color: DesignTokens.neutral600,
            ),
          ),
        ],
      ),
    );
  }
}

enum TrendDirection {
  up,
  down,
}

/// Feature Card with Image/Icon
class FlaireFeatureCard extends StatelessWidget {
  const FlaireFeatureCard({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.image,
    this.gradient,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData? icon;
  final String? image;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FlaireCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon or image
          if (icon != null || image != null)
            Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: gradient ?? DesignTokens.primaryGradient,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(DesignTokens.radiusXl),
                  topRight: Radius.circular(DesignTokens.radiusXl),
                ),
              ),
              child: Center(
                child: icon != null
                    ? Icon(
                        icon,
                        size: 48,
                        color: Colors.white,
                      )
                    : ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(DesignTokens.radiusXl),
                          topRight: Radius.circular(DesignTokens.radiusXl),
                        ),
                        child: CachedNetworkImage(
                          imageUrl: image!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 120,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[300],
                            child: const Center(
                                child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.image_not_supported),
                          ),
                        ),
                      ),
              ),
            ),
          // Content
          Padding(
            padding: const EdgeInsets.all(DesignTokens.spaceBase),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: DesignTokens.fontSizeLg,
                    fontWeight: DesignTokens.fontWeightBold,
                    color: DesignTokens.neutral900,
                  ),
                ),
                const SizedBox(height: DesignTokens.spaceSm),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: DesignTokens.fontSizeBase,
                    fontWeight: DesignTokens.fontWeightRegular,
                    color: DesignTokens.neutral600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact Info Card
class FlaireInfoCard extends StatelessWidget {
  const FlaireInfoCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.gradient,
    this.variant = FlaireInfoCardVariant.default_,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Gradient? gradient;
  final FlaireInfoCardVariant variant;

  @override
  Widget build(BuildContext context) {
    return FlaireCard(
      variant: variant == FlaireInfoCardVariant.gradient
          ? FlaireCardVariant.gradient
          : FlaireCardVariant.elevated,
      gradient: gradient,
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: variant == FlaireInfoCardVariant.gradient
                    ? Colors.white.withValues(alpha: 0.2)
                    : DesignTokens.primaryLight.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(DesignTokens.radiusMd),
              ),
              child: Icon(
                icon,
                color: variant == FlaireInfoCardVariant.gradient
                    ? Colors.white
                    : DesignTokens.primaryBase,
                size: DesignTokens.iconBase,
              ),
            ),
            const SizedBox(width: DesignTokens.spaceMd),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: DesignTokens.fontSizeSm,
                    fontWeight: DesignTokens.fontWeightMedium,
                    color: variant == FlaireInfoCardVariant.gradient
                        ? Colors.white.withValues(alpha: 0.9)
                        : DesignTokens.neutral600,
                  ),
                ),
                const SizedBox(height: DesignTokens.spaceXs),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: DesignTokens.fontSizeLg,
                    fontWeight: DesignTokens.fontWeightBold,
                    color: variant == FlaireInfoCardVariant.gradient
                        ? Colors.white
                        : DesignTokens.neutral900,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: DesignTokens.spaceXs),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: DesignTokens.fontSizeXs,
                      fontWeight: DesignTokens.fontWeightRegular,
                      color: variant == FlaireInfoCardVariant.gradient
                          ? Colors.white.withValues(alpha: 0.8)
                          : DesignTokens.neutral500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum FlaireInfoCardVariant {
  default_,
  gradient,
}
