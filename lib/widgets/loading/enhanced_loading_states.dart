import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Enhanced Loading States with Skeleton Screens
/// 
/// Provides:
/// - Skeleton screens for better perceived performance
/// - Shimmer effects for engaging loading experience
/// - Contextual loading states
/// - Error states with recovery options
class EnhancedLoadingStates {
  /// Skeleton Screen for Dashboard
  static Widget dashboardSkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        child: Column(
          children: [
            // Header skeleton
            _buildSkeletonCard(height: 120),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            
            // Quick actions skeleton
            _buildQuickActionsSkeleton(),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            
            // Cards skeleton
            _buildSkeletonCard(height: 100),
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            _buildSkeletonCard(height: 100),
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            _buildSkeletonCard(height: 100),
          ],
        ),
      ),
    );
  }
  
  /// Skeleton Screen for Study Screen
  static Widget studySkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        child: Column(
          children: [
            // Subject selection skeleton
            _buildSkeletonCard(height: 80),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            
            // Study session cards skeleton
            ...List.generate(3, (index) => Padding(
              padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
              child: _buildSkeletonCard(height: 120),
            )),
          ],
        ),
      ),
    );
  }
  
  /// Skeleton Screen for Profile Screen
  static Widget profileSkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        child: Column(
          children: [
            // Profile header skeleton
            _buildSkeletonCard(height: 150),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            
            // Stats skeleton
            Row(
              children: [
                Expanded(child: _buildSkeletonCard(height: 80)),
                const SizedBox(width: MobileFirstDesignSystem.spacingM),
                Expanded(child: _buildSkeletonCard(height: 80)),
              ],
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            
            // Settings skeleton
            ...List.generate(4, (index) => Padding(
              padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
              child: _buildSkeletonCard(height: 60),
            )),
          ],
        ),
      ),
    );
  }
  
  /// Skeleton Screen for List Items
  static Widget listSkeleton({int itemCount = 5}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
            child: _buildSkeletonCard(height: 80),
          );
        },
      ),
    );
  }
  
  /// Skeleton Screen for Cards
  static Widget cardsSkeleton({int cardCount = 3}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        children: List.generate(cardCount, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
            child: _buildSkeletonCard(height: 100),
          );
        }),
      ),
    );
  }
  
  /// Build a skeleton card
  static Widget _buildSkeletonCard({required double height}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
      ),
    );
  }
  
  /// Build quick actions skeleton
  static Widget _buildQuickActionsSkeleton() {
    return Row(
      children: [
        Expanded(child: _buildSkeletonCard(height: 100)),
        const SizedBox(width: MobileFirstDesignSystem.spacingM),
        Expanded(child: _buildSkeletonCard(height: 100)),
      ],
    );
  }
}

/// Enhanced Loading Widget with Multiple States
class EnhancedLoadingWidget extends StatefulWidget {
  final Widget child;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  
  const EnhancedLoadingWidget({
    super.key,
    required this.child,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
    this.loadingWidget,
    this.errorWidget,
  });

  @override
  State<EnhancedLoadingWidget> createState() => _EnhancedLoadingWidgetState();
}

class _EnhancedLoadingWidgetState extends State<EnhancedLoadingWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(EnhancedLoadingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading != oldWidget.isLoading) {
      if (widget.isLoading) {
        _animationController.reverse();
      } else {
        _animationController.forward();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return widget.loadingWidget ?? const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (widget.errorMessage != null) {
      return widget.errorWidget ?? _buildErrorState();
    }
    
    return FadeTransition(
      opacity: _fadeAnimation,
      child: widget.child,
    );
  }
  
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            Text(
              'Something went wrong',
              style: MobileFirstTypography.headlineMedium.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingS),
            Text(
              widget.errorMessage ?? 'Please try again',
              style: MobileFirstTypography.bodyMedium.copyWith(
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            if (widget.onRetry != null)
              ElevatedButton(
                onPressed: widget.onRetry,
                style: MobileFirstButtonStyles.primary,
                child: const Text('Try Again'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Loading Button with States
class LoadingButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSuccess;
  final bool isError;
  final Widget? icon;
  final ButtonStyle? style;
  
  const LoadingButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isSuccess = false,
    this.isError = false,
    this.icon,
    this.style,
  });

  @override
  State<LoadingButton> createState() => _LoadingButtonState();
}

class _LoadingButtonState extends State<LoadingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color buttonColor = AppTheme.primaryColor;
    Widget buttonChild = Text(widget.text);
    
    if (widget.isLoading) {
      buttonColor = Colors.grey;
      buttonChild = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          SizedBox(width: 8),
          Text('Loading...'),
        ],
      );
    } else if (widget.isSuccess) {
      buttonColor = AppTheme.successColor;
      buttonChild = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check, color: Colors.white),
          SizedBox(width: 8),
          Text('Success'),
        ],
      );
    } else if (widget.isError) {
      buttonColor = AppTheme.errorColor;
      buttonChild = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error, color: Colors.white),
          SizedBox(width: 8),
          Text('Error'),
        ],
      );
    } else if (widget.icon != null) {
      buttonChild = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.icon!,
          const SizedBox(width: 8),
          Text(widget.text),
        ],
      );
    }
    
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: ElevatedButton(
            onPressed: widget.isLoading ? null : widget.onPressed,
            style: (widget.style ?? MobileFirstButtonStyles.primary).copyWith(
              backgroundColor: WidgetStateProperty.all(buttonColor),
            ),
            child: buttonChild,
          ),
        );
      },
    );
  }
}

/// Pull-to-Refresh with Custom Animation
class CustomPullToRefresh extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final String? refreshText;
  
  const CustomPullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.refreshText,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primaryColor,
      backgroundColor: Colors.white,
      strokeWidth: 2.0,
      child: child,
    );
  }
}

/// Empty State Widget
class EmptyStateWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionText;
  final VoidCallback? onAction;
  final Color? iconColor;
  
  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.actionText,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: iconColor ?? Colors.grey[400],
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingL),
            Text(
              title,
              style: MobileFirstTypography.headlineMedium.copyWith(
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            Text(
              subtitle,
              style: MobileFirstTypography.bodyMedium.copyWith(
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: MobileFirstDesignSystem.spacingL),
              ElevatedButton(
                onPressed: onAction,
                style: MobileFirstButtonStyles.primary,
                child: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
