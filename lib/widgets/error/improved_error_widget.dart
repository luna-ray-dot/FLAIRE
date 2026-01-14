import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../theme/flaire_design_system.dart';
import '../../theme/flaire_design_helpers.dart';
import '../../utils/error_messages.dart';
import '../../utils/accessibility_helpers.dart';

/// Improved Error & Empty State Widget
///
/// Features:
/// - Lottie animations
/// - Friendly error messages
/// - Retry button with haptic feedback
/// - Multiple severity levels
/// - Accessible labels
/// - Dark mode support

class FlaireErrorWidget extends StatelessWidget {
  final FlaireError error;
  final bool showAnimation;
  final double? animationSize;

  const FlaireErrorWidget({
    super.key,
    required this.error,
    this.showAnimation = true,
    this.animationSize,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${_getSeverityLabel()} ${error.message}',
      liveRegion: true,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(FlaireSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animation or Icon
              if (showAnimation) _buildAnimation(context),

              spaceLg,

              // Error message
              FlaireAccessibility.heading(
                text: error.message,
                style: FlaireTypography.h5.copyWith(
                  color: _getTextColor(context),
                ),
                level: 1,
              ),

              if (error.details != null) ...[
                spaceSm,
                Text(
                  error.details!,
                  style: FlaireTypography.bodySmall.copyWith(
                    color: FlaireColorHelpers.textSecondary(context),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],

              if (error.helpTip != null) ...[
                spaceMd,
                Container(
                  padding: EdgeInsets.all(FlaireSpacing.md),
                  decoration: BoxDecoration(
                    color: FlaireColors.info.withValues(alpha: 0.1),
                    borderRadius: FlaireBorderRadius.mdRadius,
                    border: Border.all(
                      color: FlaireColors.info.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: FlaireColors.info,
                        size: FlaireIconSizes.md,
                      ),
                      hSpaceSm,
                      Flexible(
                        child: Text(
                          error.helpTip!,
                          style: FlaireTypography.bodySmall.copyWith(
                            color: FlaireColors.info,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (error.action != null) ...[
                spaceXl,
                FlaireAccessibility.button(
                  semanticLabel: error.actionLabel ?? 'Action',
                  semanticHint: 'Double tap to perform action',
                  isPrimary: true,
                  onPressed: error.action,
                  child: Text(error.actionLabel ?? 'Try Again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimation(BuildContext context) {
    final size = animationSize ?? 200.0;
    final animationAsset = _getAnimationAsset();

    if (animationAsset != null && animationAsset.startsWith('assets/')) {
      // Use Lottie animation if available
      return Semantics(
        label: _getAnimationDescription(),
        image: true,
        child: Lottie.asset(
          animationAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          repeat: error.severity == ErrorSeverity.info,
          // Respect reduce motion
          animate: !FlaireAccessibility.shouldReduceMotion(context),
        ),
      );
    } else {
      // Fallback to icon
      return FlaireAccessibility.semanticImage(
        description: _getAnimationDescription(),
        isDecorative: false,
        image: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _getIconColor().withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _getIcon(),
            size: size * 0.5,
            color: _getIconColor(),
          ),
        ),
      );
    }
  }

  String? _getAnimationAsset() {
    // Map error types to Lottie animations
    // You'll need to add these animations to assets/animations/
    final message = error.message.toLowerCase();

    if (message.contains('internet') || message.contains('network')) {
      return 'assets/animations/no_connection.json';
    } else if (message.contains('empty') || message.contains('no ')) {
      return 'assets/animations/empty_box.json';
    } else if (message.contains('search')) {
      return 'assets/animations/no_results.json';
    } else if (message.contains('maintenance')) {
      return 'assets/animations/maintenance.json';
    } else if (error.severity == ErrorSeverity.error ||
        error.severity == ErrorSeverity.critical) {
      return 'assets/animations/error.json';
    } else if (error.severity == ErrorSeverity.warning) {
      return 'assets/animations/warning.json';
    } else if (error.severity == ErrorSeverity.info) {
      return 'assets/animations/info.json';
    }

    return null;
  }

  String _getAnimationDescription() {
    switch (error.severity) {
      case ErrorSeverity.info:
        return 'Information icon';
      case ErrorSeverity.warning:
        return 'Warning icon';
      case ErrorSeverity.error:
      case ErrorSeverity.critical:
        return 'Error icon';
    }
  }

  IconData _getIcon() {
    final message = error.message.toLowerCase();

    if (message.contains('internet') || message.contains('network')) {
      return Icons.wifi_off;
    } else if (message.contains('empty') || message.contains('no ')) {
      return Icons.inbox_outlined;
    } else if (message.contains('search')) {
      return Icons.search_off;
    } else if (message.contains('maintenance')) {
      return Icons.construction_outlined;
    }

    switch (error.severity) {
      case ErrorSeverity.info:
        return Icons.info_outline;
      case ErrorSeverity.warning:
        return Icons.warning_amber_outlined;
      case ErrorSeverity.error:
      case ErrorSeverity.critical:
        return Icons.error_outline;
    }
  }

  Color _getIconColor() {
    switch (error.severity) {
      case ErrorSeverity.info:
        return FlaireColors.info;
      case ErrorSeverity.warning:
        return FlaireColors.warning;
      case ErrorSeverity.error:
      case ErrorSeverity.critical:
        return FlaireColors.error;
    }
  }

  Color _getTextColor(BuildContext context) {
    if (error.severity == ErrorSeverity.critical) {
      return FlaireColors.error;
    }
    return FlaireColorHelpers.textPrimary(context);
  }

  String _getSeverityLabel() {
    switch (error.severity) {
      case ErrorSeverity.info:
        return 'Information:';
      case ErrorSeverity.warning:
        return 'Warning:';
      case ErrorSeverity.error:
        return 'Error:';
      case ErrorSeverity.critical:
        return 'Critical Error:';
    }
  }
}

/// Compact error widget for inline display
class FlaireInlineError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const FlaireInlineError({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Error: $message',
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(FlaireSpacing.md),
        decoration: BoxDecoration(
          color: FlaireColors.error.withValues(alpha: 0.1),
          borderRadius: FlaireBorderRadius.mdRadius,
          border: Border.all(
            color: FlaireColors.error.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: FlaireColors.error,
              size: FlaireIconSizes.md,
            ),
            hSpaceMd,
            Expanded(
              child: Text(
                message,
                style: FlaireTypography.bodySmall.copyWith(
                  color: FlaireColors.error,
                ),
              ),
            ),
            if (onRetry != null) ...[
              hSpaceSm,
              FlaireAccessibility.labelIconButton(
                icon: Icons.refresh,
                label: 'Retry',
                onPressed: onRetry!,
                color: FlaireColors.error,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty state widget with call-to-action
class FlaireEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData? icon;
  final String? lottieAsset;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double animationSize;

  const FlaireEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.lottieAsset,
    this.actionLabel,
    this.onAction,
    this.animationSize = 200.0,
  });

  @override
  Widget build(BuildContext context) {
    return FlaireErrorWidget(
      error: FlaireError(
        message: title,
        details: message,
        severity: ErrorSeverity.info,
        actionLabel: actionLabel,
        action: onAction,
      ),
      animationSize: animationSize,
    );
  }

  // Convenience constructors for common empty states

  factory FlaireEmptyState.noFlashcards({VoidCallback? onCreate}) {
    return FlaireEmptyState(
      title: 'No Flashcards Yet',
      message: 'Create your first deck to get started!',
      lottieAsset: 'assets/animations/empty_flashcards.json',
      actionLabel: 'Create Deck',
      onAction: onCreate,
    );
  }

  factory FlaireEmptyState.noExams({VoidCallback? onCreate}) {
    return FlaireEmptyState(
      title: 'No Exams Scheduled',
      message: 'Create an exam to start practicing!',
      lottieAsset: 'assets/animations/empty_exams.json',
      actionLabel: 'Create Exam',
      onAction: onCreate,
    );
  }

  factory FlaireEmptyState.noSearchResults({VoidCallback? onClear}) {
    return FlaireEmptyState(
      title: 'No Results Found',
      message: 'Try different keywords or filters',
      lottieAsset: 'assets/animations/no_results.json',
      actionLabel: 'Clear Filters',
      onAction: onClear,
    );
  }

  factory FlaireEmptyState.noActivity() {
    return FlaireEmptyState(
      title: 'No Recent Activity',
      message: 'Start studying to see your progress here!',
      lottieAsset: 'assets/animations/empty_activity.json',
    );
  }

  factory FlaireEmptyState.noBookmarks() {
    return FlaireEmptyState(
      title: 'No Bookmarks',
      message: 'Bookmark important flashcards to find them quickly',
      lottieAsset: 'assets/animations/empty_bookmarks.json',
    );
  }
}

/// Loading widget with message
class FlaireLoadingWidget extends StatelessWidget {
  final String message;
  final bool showAnimation;

  const FlaireLoadingWidget({
    super.key,
    this.message = 'Loading...',
    this.showAnimation = true,
  });

  @override
  Widget build(BuildContext context) {
    return FlaireAccessibility.loading(
      message: message,
      showSpinner: showAnimation,
    );
  }
}
