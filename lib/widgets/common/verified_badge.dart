import 'package:flutter/material.dart';

/// A reusable verified badge widget that displays a blue checkmark
/// like Instagram/Twitter for verified creators.
///
/// This badge should be displayed next to the username of verified creators
/// throughout the app (profiles, marketplace, leaderboards, groups, etc.)
///
/// Usage:
/// ```dart
/// Row(
///   children: [
///     Text(username),
///     if (isVerifiedCreator) const VerifiedBadge(),
///   ],
/// )
/// ```
class VerifiedBadge extends StatelessWidget {
  /// Size of the badge. Defaults to 16.
  final double size;

  /// Color of the badge. Defaults to Instagram blue (#3897F0).
  final Color? color;

  /// Whether to show a tooltip on long press.
  final bool showTooltip;

  /// Custom tooltip message.
  final String tooltipMessage;

  /// Whether to add left margin. Defaults to true.
  final bool withMargin;

  const VerifiedBadge({
    super.key,
    this.size = 16,
    this.color,
    this.showTooltip = true,
    this.tooltipMessage = 'Verified Creator',
    this.withMargin = true,
  });

  /// Instagram/Twitter blue color
  static const Color verifiedBlue = Color(0xFF3897F0);

  /// Small size preset (12px)
  const VerifiedBadge.small({
    super.key,
    this.color,
    this.showTooltip = true,
    this.tooltipMessage = 'Verified Creator',
    this.withMargin = true,
  }) : size = 12;

  /// Medium size preset (16px) - default
  const VerifiedBadge.medium({
    super.key,
    this.color,
    this.showTooltip = true,
    this.tooltipMessage = 'Verified Creator',
    this.withMargin = true,
  }) : size = 16;

  /// Large size preset (20px)
  const VerifiedBadge.large({
    super.key,
    this.color,
    this.showTooltip = true,
    this.tooltipMessage = 'Verified Creator',
    this.withMargin = true,
  }) : size = 20;

  /// Extra large size preset (24px) for profile headers
  const VerifiedBadge.xlarge({
    super.key,
    this.color,
    this.showTooltip = true,
    this.tooltipMessage = 'Verified Creator',
    this.withMargin = true,
  }) : size = 24;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      margin: withMargin ? const EdgeInsets.only(left: 4) : null,
      child: Icon(
        Icons.verified,
        size: size,
        color: color ?? verifiedBlue,
      ),
    );

    if (showTooltip) {
      return Tooltip(
        message: tooltipMessage,
        child: badge,
      );
    }

    return badge;
  }
}

/// A widget that conditionally shows a verified badge next to content.
///
/// This is a convenience wrapper that only shows the badge when
/// [isVerified] is true.
class VerifiedBadgeWrapper extends StatelessWidget {
  /// Whether to show the verified badge.
  final bool isVerified;

  /// The child widget (typically the username text).
  final Widget child;

  /// Size of the badge if shown.
  final double badgeSize;

  /// Optional spacing between child and badge.
  final double spacing;

  const VerifiedBadgeWrapper({
    super.key,
    required this.isVerified,
    required this.child,
    this.badgeSize = 16,
    this.spacing = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVerified) {
      return child;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: child),
        SizedBox(width: spacing),
        VerifiedBadge(size: badgeSize, withMargin: false),
      ],
    );
  }
}

/// A username display widget with optional verified badge.
///
/// Combines a username text with an optional verified badge in a
/// consistent, reusable way.
class VerifiedUsername extends StatelessWidget {
  /// The username to display.
  final String username;

  /// Whether the user is a verified creator.
  final bool isVerified;

  /// Text style for the username.
  final TextStyle? style;

  /// Size of the verified badge.
  final double badgeSize;

  /// Maximum lines for the username. Defaults to 1.
  final int maxLines;

  /// Text overflow behavior. Defaults to ellipsis.
  final TextOverflow overflow;

  const VerifiedUsername({
    super.key,
    required this.username,
    required this.isVerified,
    this.style,
    this.badgeSize = 16,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            username,
            style: style,
            maxLines: maxLines,
            overflow: overflow,
          ),
        ),
        if (isVerified) VerifiedBadge(size: badgeSize),
      ],
    );
  }
}

/// Extension on User model to easily create verified username widgets.
///
/// Usage:
/// ```dart
/// user.verifiedUsername(style: TextStyle(...))
/// ```
extension VerifiedBadgeExtension on bool {
  /// Returns a VerifiedBadge widget if this boolean is true, otherwise SizedBox.
  Widget get badge => this ? const VerifiedBadge() : const SizedBox.shrink();

  /// Returns a VerifiedBadge of specified size if true.
  Widget badgeOfSize(double size) =>
      this ? VerifiedBadge(size: size) : const SizedBox.shrink();
}
