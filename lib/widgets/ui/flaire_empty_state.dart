import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';
import 'flaire_button.dart';

/// FLAIRE Empty State Component System
/// Beautiful empty states for various scenarios

/// Base Empty State
class FlaireEmptyState extends StatelessWidget {
  const FlaireEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.illustration,
    this.action,
    this.secondaryAction,
    this.gradient,
  });

  final String title;
  final String description;
  final IconData? icon;
  final Widget? illustration;
  final FlaireEmptyStateAction? action;
  final FlaireEmptyStateAction? secondaryAction;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.space2xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration or icon
            if (illustration != null)
              illustration!
            else if (icon != null)
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: gradient ?? DesignTokens.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 64,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            const SizedBox(height: DesignTokens.spaceLg),
            // Title
            Text(
              title,
              style: const TextStyle(
                fontSize: DesignTokens.fontSize2xl,
                fontWeight: DesignTokens.fontWeightBold,
                color: DesignTokens.neutral900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignTokens.spaceMd),
            // Description
            Text(
              description,
              style: const TextStyle(
                fontSize: DesignTokens.fontSizeBase,
                fontWeight: DesignTokens.fontWeightRegular,
                color: DesignTokens.neutral600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            // Actions
            if (action != null) ...[
              const SizedBox(height: DesignTokens.spaceLg),
              FlaireButton(
                onPressed: action!.onPressed,
                variant: FlaireButtonVariant.primary,
                size: FlaireButtonSize.large,
                leadingIcon: action!.icon,
                child: Text(action!.label),
              ),
            ],
            if (secondaryAction != null) ...[
              const SizedBox(height: DesignTokens.spaceMd),
              FlaireButton(
                onPressed: secondaryAction!.onPressed,
                variant: FlaireButtonVariant.ghost,
                leadingIcon: secondaryAction!.icon,
                child: Text(secondaryAction!.label),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FlaireEmptyStateAction {
  const FlaireEmptyStateAction({
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
}

/// No Data Empty State
class FlaireNoDataState extends StatelessWidget {
  const FlaireNoDataState({
    super.key,
    required this.title,
    required this.description,
    this.action,
  });

  final String title;
  final String description;
  final FlaireEmptyStateAction? action;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: title,
      description: description,
      icon: Icons.inbox_outlined,
      gradient: DesignTokens.primaryGradient,
      action: action,
    );
  }
}

/// No Results Empty State (for search/filter)
class FlaireNoResultsState extends StatelessWidget {
  const FlaireNoResultsState({
    super.key,
    required this.searchQuery,
    this.onClear,
  });

  final String searchQuery;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: 'No results found',
      description:
          'We couldn\'t find anything matching "$searchQuery". Try adjusting your search or filters.',
      icon: Icons.search_off,
      gradient: DesignTokens.infoGradient,
      action: onClear != null
          ? FlaireEmptyStateAction(
              label: 'Clear Search',
              onPressed: onClear!,
              icon: Icons.clear,
            )
          : null,
    );
  }
}

/// Error State
class FlaireErrorState extends StatelessWidget {
  const FlaireErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.description = 'We encountered an error. Please try again.',
    this.onRetry,
  });

  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: title,
      description: description,
      icon: Icons.error_outline,
      gradient: DesignTokens.errorGradient,
      action: onRetry != null
          ? FlaireEmptyStateAction(
              label: 'Try Again',
              onPressed: onRetry!,
              icon: Icons.refresh,
            )
          : null,
    );
  }
}

/// Network Error State
class FlaireNetworkErrorState extends StatelessWidget {
  const FlaireNetworkErrorState({
    super.key,
    this.onRetry,
  });

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: 'No internet connection',
      description: 'Please check your internet connection and try again.',
      icon: Icons.wifi_off,
      gradient: DesignTokens.warningGradient,
      action: onRetry != null
          ? FlaireEmptyStateAction(
              label: 'Retry',
              onPressed: onRetry!,
              icon: Icons.refresh,
            )
          : null,
    );
  }
}

/// Permission Denied State
class FlairePermissionDeniedState extends StatelessWidget {
  const FlairePermissionDeniedState({
    super.key,
    required this.permissionName,
    this.onRequestPermission,
  });

  final String permissionName;
  final VoidCallback? onRequestPermission;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: '$permissionName permission required',
      description:
          'We need $permissionName permission to continue. Please grant the permission to use this feature.',
      icon: Icons.lock_outline,
      gradient: DesignTokens.warningGradient,
      action: onRequestPermission != null
          ? FlaireEmptyStateAction(
              label: 'Grant Permission',
              onPressed: onRequestPermission!,
              icon: Icons.settings,
            )
          : null,
    );
  }
}

/// Coming Soon State
class FlaireComingSoonState extends StatelessWidget {
  const FlaireComingSoonState({
    super.key,
    required this.featureName,
    this.description,
  });

  final String featureName;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: '$featureName coming soon',
      description: description ??
          'This feature is currently under development. Stay tuned for updates!',
      icon: Icons.rocket_launch_outlined,
      gradient: DesignTokens.accentGradient,
    );
  }
}

/// Maintenance State
class FlaireMaintenanceState extends StatelessWidget {
  const FlaireMaintenanceState({
    super.key,
    this.estimatedTime,
  });

  final String? estimatedTime;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: 'Under maintenance',
      description: estimatedTime != null
          ? 'We\'re performing scheduled maintenance. We\'ll be back $estimatedTime.'
          : 'We\'re performing scheduled maintenance. Please check back soon.',
      icon: Icons.construction_outlined,
      gradient: DesignTokens.infoGradient,
    );
  }
}

/// Account Required State
class FlaireAccountRequiredState extends StatelessWidget {
  const FlaireAccountRequiredState({
    super.key,
    required this.featureName,
    this.onSignIn,
    this.onSignUp,
  });

  final String featureName;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignUp;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: 'Account required',
      description: 'You need to be signed in to access $featureName.',
      icon: Icons.person_outline,
      gradient: DesignTokens.primaryGradient,
      action: onSignIn != null
          ? FlaireEmptyStateAction(
              label: 'Sign In',
              onPressed: onSignIn!,
              icon: Icons.login,
            )
          : null,
      secondaryAction: onSignUp != null
          ? FlaireEmptyStateAction(
              label: 'Create Account',
              onPressed: onSignUp!,
              icon: Icons.person_add,
            )
          : null,
    );
  }
}

/// Premium Feature State
class FlairePremiumRequiredState extends StatelessWidget {
  const FlairePremiumRequiredState({
    super.key,
    required this.featureName,
    this.onUpgrade,
  });

  final String featureName;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    return FlaireEmptyState(
      title: 'Premium feature',
      description:
          '$featureName is available for premium members. Upgrade now to unlock this and many more features!',
      icon: Icons.workspace_premium,
      gradient: DesignTokens.sunsetGradient,
      action: onUpgrade != null
          ? FlaireEmptyStateAction(
              label: 'Upgrade to Premium',
              onPressed: onUpgrade!,
              icon: Icons.arrow_upward,
            )
          : null,
    );
  }
}

/// Compact Empty State (for smaller spaces)
class FlaireCompactEmptyState extends StatelessWidget {
  const FlaireCompactEmptyState({
    super.key,
    required this.message,
    this.icon,
  });

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.spaceBase),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 48,
                color: DesignTokens.neutral400,
              ),
              const SizedBox(height: DesignTokens.spaceMd),
            ],
            Text(
              message,
              style: const TextStyle(
                fontSize: DesignTokens.fontSizeBase,
                fontWeight: DesignTokens.fontWeightMedium,
                color: DesignTokens.neutral600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Illustration placeholder (for custom illustrations)
class FlaireIllustrationPlaceholder extends StatelessWidget {
  const FlaireIllustrationPlaceholder({
    super.key,
    required this.icon,
    this.size = 120.0,
    this.gradient,
  });

  final IconData icon;
  final double size;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient ?? DesignTokens.primaryGradient,
        shape: BoxShape.circle,
        boxShadow: DesignTokens.shadowMd,
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }
}

/// Empty List Message (inline)
class FlaireEmptyListMessage extends StatelessWidget {
  const FlaireEmptyListMessage({
    super.key,
    required this.message,
    this.icon,
    this.action,
  });

  final String message;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DesignTokens.space2xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: DesignTokens.neutral100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: DesignTokens.neutral400,
              ),
            ),
            const SizedBox(height: DesignTokens.spaceBase),
          ],
          Text(
            message,
            style: const TextStyle(
              fontSize: DesignTokens.fontSizeBase,
              fontWeight: DesignTokens.fontWeightMedium,
              color: DesignTokens.neutral600,
            ),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: DesignTokens.spaceBase),
            action!,
          ],
        ],
      ),
    );
  }
}
