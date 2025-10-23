import 'package:flutter/material.dart';
import '../../core/design/design_tokens.dart';
import '../haptic/haptic_widgets.dart';

/// Pull-to-refresh widgets with haptic feedback
///
/// Provides:
/// - HapticRefreshIndicator: RefreshIndicator with haptic feedback
/// - RefreshableListView: ListView with built-in refresh
/// - RefreshableGridView: GridView with built-in refresh
/// - Success/error states with visual feedback
///
/// Features:
/// - Haptic feedback on pull/release
/// - Success/error messages
/// - Custom refresh triggers
/// - Design token compliance

/// Refresh indicator with haptic feedback and visual states
class HapticRefreshIndicator extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final Color? color;
  final Color? backgroundColor;
  final double displacement;
  final double edgeOffset;
  final String? successMessage;
  final String? errorMessage;
  final Duration? successDuration;

  const HapticRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.color,
    this.backgroundColor,
    this.displacement = 40.0,
    this.edgeOffset = 0.0,
    this.successMessage,
    this.errorMessage,
    this.successDuration = const Duration(seconds: 2),
  });

  @override
  State<HapticRefreshIndicator> createState() => _HapticRefreshIndicatorState();
}

class _HapticRefreshIndicatorState extends State<HapticRefreshIndicator> {
  bool _isRefreshing = false;
  String? _statusMessage;

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _statusMessage = null;
    });

    // Haptic feedback on pull
    await HapticService.feedback(HapticType.medium);

    try {
      await widget.onRefresh();

      // Success haptic
      await HapticService.feedback(HapticType.success);

      if (widget.successMessage != null && mounted) {
        setState(() {
          _statusMessage = widget.successMessage;
        });

        // Clear success message after duration
        if (widget.successDuration != null) {
          Future.delayed(widget.successDuration!, () {
            if (mounted) {
              setState(() {
                _statusMessage = null;
              });
            }
          });
        }
      }
    } catch (error) {
      // Error haptic
      await HapticService.feedback(HapticType.error);

      if (widget.errorMessage != null && mounted) {
        setState(() {
          _statusMessage = widget.errorMessage;
        });

        // Show error for longer
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _statusMessage = null;
            });
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _handleRefresh,
          color: widget.color ?? DesignTokens.primary,
          backgroundColor: widget.backgroundColor ?? DesignTokens.neutral0,
          displacement: widget.displacement,
          edgeOffset: widget.edgeOffset,
          child: widget.child,
        ),
        if (_statusMessage != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: DesignTokens.space4,
                  vertical: DesignTokens.space3,
                ),
                decoration: BoxDecoration(
                  color: _statusMessage == widget.successMessage
                      ? DesignTokens.success
                      : DesignTokens.error,
                  borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
                ),
                child: Row(
                  children: [
                    Icon(
                      _statusMessage == widget.successMessage
                          ? Icons.check_circle
                          : Icons.error,
                      color: DesignTokens.neutral0,
                      size: 20,
                    ),
                    SizedBox(width: DesignTokens.space2),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: DesignTokens.bodyMedium.copyWith(
                          color: DesignTokens.neutral0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Refreshable ListView with haptic feedback
class RefreshableListView extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final ScrollController? controller;
  final String? successMessage;
  final String? errorMessage;

  const RefreshableListView({
    super.key,
    required this.onRefresh,
    required this.children,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.controller,
    this.successMessage = 'Refreshed successfully',
    this.errorMessage = 'Failed to refresh',
  });

  @override
  Widget build(BuildContext context) {
    return HapticRefreshIndicator(
      onRefresh: onRefresh,
      successMessage: successMessage,
      errorMessage: errorMessage,
      child: ListView(
        padding: padding,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        shrinkWrap: shrinkWrap,
        controller: controller,
        children: children,
      ),
    );
  }
}

/// Refreshable ListView.builder with haptic feedback
class RefreshableListViewBuilder extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final ScrollController? controller;
  final String? successMessage;
  final String? errorMessage;
  final Widget? separator;

  const RefreshableListViewBuilder({
    super.key,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.controller,
    this.successMessage = 'Refreshed successfully',
    this.errorMessage = 'Failed to refresh',
    this.separator,
  });

  @override
  Widget build(BuildContext context) {
    return HapticRefreshIndicator(
      onRefresh: onRefresh,
      successMessage: successMessage,
      errorMessage: errorMessage,
      child: separator != null
          ? ListView.separated(
              padding: padding,
              physics: physics ?? const AlwaysScrollableScrollPhysics(),
              shrinkWrap: shrinkWrap,
              controller: controller,
              itemCount: itemCount,
              itemBuilder: itemBuilder,
              separatorBuilder: (context, index) => separator!,
            )
          : ListView.builder(
              padding: padding,
              physics: physics ?? const AlwaysScrollableScrollPhysics(),
              shrinkWrap: shrinkWrap,
              controller: controller,
              itemCount: itemCount,
              itemBuilder: itemBuilder,
            ),
    );
  }
}

/// Refreshable GridView with haptic feedback
class RefreshableGridView extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final List<Widget> children;
  final int crossAxisCount;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double childAspectRatio;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final ScrollController? controller;
  final String? successMessage;
  final String? errorMessage;

  const RefreshableGridView({
    super.key,
    required this.onRefresh,
    required this.children,
    this.crossAxisCount = 2,
    this.mainAxisSpacing = 16,
    this.crossAxisSpacing = 16,
    this.childAspectRatio = 1.0,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.controller,
    this.successMessage = 'Refreshed successfully',
    this.errorMessage = 'Failed to refresh',
  });

  @override
  Widget build(BuildContext context) {
    return HapticRefreshIndicator(
      onRefresh: onRefresh,
      successMessage: successMessage,
      errorMessage: errorMessage,
      child: GridView.count(
        padding: padding,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        shrinkWrap: shrinkWrap,
        controller: controller,
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: childAspectRatio,
        children: children,
      ),
    );
  }
}

/// Refreshable GridView.builder with haptic feedback
class RefreshableGridViewBuilder extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final int crossAxisCount;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double childAspectRatio;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final ScrollController? controller;
  final String? successMessage;
  final String? errorMessage;

  const RefreshableGridViewBuilder({
    super.key,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    this.crossAxisCount = 2,
    this.mainAxisSpacing = 16,
    this.crossAxisSpacing = 16,
    this.childAspectRatio = 1.0,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.controller,
    this.successMessage = 'Refreshed successfully',
    this.errorMessage = 'Failed to refresh',
  });

  @override
  Widget build(BuildContext context) {
    return HapticRefreshIndicator(
      onRefresh: onRefresh,
      successMessage: successMessage,
      errorMessage: errorMessage,
      child: GridView.builder(
        padding: padding,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        shrinkWrap: shrinkWrap,
        controller: controller,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: mainAxisSpacing,
          crossAxisSpacing: crossAxisSpacing,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      ),
    );
  }
}

/// Custom scroll view with refresh
class RefreshableCustomScrollView extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final String? successMessage;
  final String? errorMessage;

  const RefreshableCustomScrollView({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.controller,
    this.physics,
    this.successMessage = 'Refreshed successfully',
    this.errorMessage = 'Failed to refresh',
  });

  @override
  Widget build(BuildContext context) {
    return HapticRefreshIndicator(
      onRefresh: onRefresh,
      successMessage: successMessage,
      errorMessage: errorMessage,
      child: CustomScrollView(
        controller: controller,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}
