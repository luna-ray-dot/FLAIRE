import 'package:flutter/material.dart';
import '../../config/responsive_typography.dart';

/// Enterprise-standard Empty State Widget
///
/// Displays user-friendly empty states with:
/// - Animated illustrations
/// - Clear messaging
/// - Actionable CTAs
/// - Helpful tips
///
/// Usage:
/// ```dart
/// EmptyStateWidget(
///   icon: Icons.inbox,
///   title: 'No Messages',
///   message: 'Your inbox is empty',
///   actionLabel: 'Start Conversation',
///   onAction: () => _startNewConversation(),
/// )
/// ```
class EmptyStateWidget extends StatefulWidget {
  /// Main icon to display
  final IconData icon;

  /// Primary title text
  final String title;

  /// Secondary message text (optional)
  final String? message;

  /// Helpful tip text (optional)
  final String? tip;

  /// CTA button label (optional)
  final String? actionLabel;

  /// CTA button callback (optional)
  final VoidCallback? onAction;

  /// Custom illustration widget (optional, overrides icon)
  final Widget? illustration;

  /// Icon color (defaults to grey)
  final Color? iconColor;

  /// Icon size (defaults to 80)
  final double? iconSize;

  /// Enable bounce animation
  final bool animated;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.tip,
    this.actionLabel,
    this.onAction,
    this.illustration,
    this.iconColor,
    this.iconSize,
    this.animated = true,
  });

  @override
  State<EmptyStateWidget> createState() => _EmptyStateWidgetState();
}

class _EmptyStateWidgetState extends State<EmptyStateWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    if (widget.animated) {
      _controller = AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this,
      );

      _bounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Curves.elasticOut,
        ),
      );

      _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
        ),
      );

      _controller.forward();
    }
  }

  @override
  void dispose() {
    if (widget.animated) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animated) {
      return _buildContent(context, 1.0, 1.0);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return _buildContent(
          context,
          _bounceAnimation.value,
          _fadeAnimation.value,
        );
      },
    );
  }

  Widget _buildContent(
      BuildContext context, double bounceValue, double fadeValue) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration or Icon
            Opacity(
              opacity: fadeValue,
              child: Transform.scale(
                scale: bounceValue,
                child: widget.illustration ?? _buildDefaultIllustration(),
              ),
            ),

            const SizedBox(height: 24),

            // Title
            Opacity(
              opacity: fadeValue,
              child: Text(
                widget.title,
                style: ResponsiveTypography.title1(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // Message
            if (widget.message != null) ...[
              const SizedBox(height: 12),
              Opacity(
                opacity: fadeValue,
                child: Text(
                  widget.message!,
                  style: ResponsiveTypography.body1(context).copyWith(
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],

            // Tip
            if (widget.tip != null) ...[
              const SizedBox(height: 16),
              Opacity(
                opacity: fadeValue,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: Colors.blue[700],
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.tip!,
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.blue[800],
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Action Button
            if (widget.actionLabel != null && widget.onAction != null) ...[
              const SizedBox(height: 24),
              Opacity(
                opacity: fadeValue,
                child: ElevatedButton.icon(
                  onPressed: widget.onAction,
                  icon: const Icon(Icons.add),
                  label: Text(widget.actionLabel!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultIllustration() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: (widget.iconColor ?? Colors.grey[400])!.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        widget.icon,
        size: widget.iconSize ?? 80,
        color: widget.iconColor ?? Colors.grey[400],
      ),
    );
  }
}

/// Pre-configured empty state widgets for common scenarios

class NoMessagesEmptyState extends StatelessWidget {
  final VoidCallback? onStartConversation;

  const NoMessagesEmptyState({
    super.key,
    this.onStartConversation,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.chat_bubble_outline,
      title: 'No Messages',
      message: 'Your conversation is empty',
      tip: 'Start chatting to see messages here',
      actionLabel: onStartConversation != null ? 'Send Message' : null,
      onAction: onStartConversation,
      iconColor: Colors.blue,
    );
  }
}

class NoBattlesEmptyState extends StatelessWidget {
  final VoidCallback? onCreateBattle;

  const NoBattlesEmptyState({
    super.key,
    this.onCreateBattle,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.military_tech,
      title: 'No Battles Yet',
      message: 'Challenge your friends to a battle!',
      tip: 'Battles are a fun way to test your knowledge',
      actionLabel: 'Create Battle',
      onAction: onCreateBattle,
      iconColor: Colors.orange,
    );
  }
}

class NoFriendsEmptyState extends StatelessWidget {
  final VoidCallback? onAddFriend;

  const NoFriendsEmptyState({
    super.key,
    this.onAddFriend,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.people_outline,
      title: 'No Friends Yet',
      message: 'Add friends to study together',
      tip: 'Search for friends by name or email',
      actionLabel: 'Add Friends',
      onAction: onAddFriend,
      iconColor: Colors.green,
    );
  }
}

class NoAchievementsEmptyState extends StatelessWidget {
  const NoAchievementsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.emoji_events_outlined,
      title: 'No Achievements',
      message: 'Complete battles and study to earn achievements',
      tip: 'Your first achievement is just around the corner!',
      iconColor: Colors.amber,
    );
  }
}

class NoActivityEmptyState extends StatelessWidget {
  const NoActivityEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.history,
      title: 'No Recent Activity',
      message: 'Your activity will appear here',
      tip: 'Start studying or battling to see your progress',
      iconColor: Colors.purple,
    );
  }
}

class NoResultsEmptyState extends StatelessWidget {
  final VoidCallback? onClearFilters;

  const NoResultsEmptyState({
    super.key,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.search_off,
      title: 'No Results Found',
      message: 'Try adjusting your search or filters',
      actionLabel: onClearFilters != null ? 'Clear Filters' : null,
      onAction: onClearFilters,
      iconColor: Colors.grey,
    );
  }
}

class NoInternetEmptyState extends StatelessWidget {
  final VoidCallback? onRetry;

  const NoInternetEmptyState({
    super.key,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.wifi_off,
      title: 'No Internet Connection',
      message: 'Please check your connection and try again',
      tip: 'Some features may be limited offline',
      actionLabel: 'Retry',
      onAction: onRetry,
      iconColor: Colors.red,
    );
  }
}
