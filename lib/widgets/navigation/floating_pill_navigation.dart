import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' show ImageFilter;

/// Floating Pill Navigation Item
class FloatingNavigationItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final Color? color;

  const FloatingNavigationItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.color,
  });
}

/// Floating Pill Bottom Navigation Bar
///
/// A modern, glassmorphic navigation bar with smooth morphing animations.
/// Features:
/// - Glassmorphic background with backdrop blur
/// - Morphing indicator blob that follows selected item
/// - Icons expand to show labels when selected
/// - Haptic feedback on selection
/// - Floating appearance with rounded corners
///
/// Usage:
/// ```dart
/// FloatingPillNavigation(
///   currentIndex: _currentIndex,
///   onTap: (index) => setState(() => _currentIndex = index),
///   items: [
///     FloatingNavigationItem(
///       icon: Icons.home_outlined,
///       activeIcon: Icons.home,
///       label: 'Home',
///     ),
///     // ... more items
///   ],
/// )
/// ```
class FloatingPillNavigation extends StatefulWidget {
  const FloatingPillNavigation({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.backgroundColor,
    this.blur = 25.0,
    this.opacity = 0.85,
    this.height = 72.0,
    this.borderRadius = 36.0,
    this.horizontalPadding = 16.0,
    this.bottomPadding = 16.0,
    this.indicatorColor,
    this.selectedItemColor,
    this.unselectedItemColor,
    this.animationDuration = const Duration(milliseconds: 300),
    this.enableHapticFeedback = true,
  });

  final List<FloatingNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color? backgroundColor;
  final double blur;
  final double opacity;
  final double height;
  final double borderRadius;
  final double horizontalPadding;
  final double bottomPadding;
  final Color? indicatorColor;
  final Color? selectedItemColor;
  final Color? unselectedItemColor;
  final Duration animationDuration;
  final bool enableHapticFeedback;

  @override
  State<FloatingPillNavigation> createState() => _FloatingPillNavigationState();
}

class _FloatingPillNavigationState extends State<FloatingPillNavigation>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  int _previousIndex = 0;

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
    _animationController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FloatingPillNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _animationController.forward(from: 0.0);
    }
  }

  void _handleTap(int index) {
    if (index != widget.currentIndex) {
      if (widget.enableHapticFeedback) {
        HapticFeedback.selectionClick();
      }
      widget.onTap(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    // Calculate item width based on screen width and number of items
    final navigationWidth = screenWidth - (widget.horizontalPadding * 2);
    final itemWidth = navigationWidth / widget.items.length;

    return Positioned(
      left: widget.horizontalPadding,
      right: widget.horizontalPadding,
      bottom: widget.bottomPadding + mediaQuery.padding.bottom,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: widget.blur,
            sigmaY: widget.blur,
          ),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: (widget.backgroundColor ?? theme.colorScheme.surface)
                  .withValues(alpha: widget.opacity),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Morphing indicator blob
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    final startPosition = _previousIndex * itemWidth;
                    final endPosition = widget.currentIndex * itemWidth;
                    final currentPosition = startPosition +
                        (endPosition - startPosition) * _animation.value;

                    return Positioned(
                      left: currentPosition + (itemWidth * 0.1),
                      top: widget.height * 0.15,
                      child: AnimatedContainer(
                        duration: widget.animationDuration,
                        width: itemWidth * 0.8,
                        height: widget.height * 0.7,
                        decoration: BoxDecoration(
                          color: (widget.indicatorColor ??
                                  theme.colorScheme.primaryContainer)
                              .withValues(alpha: 0.5),
                          borderRadius:
                              BorderRadius.circular(widget.borderRadius * 0.7),
                          boxShadow: [
                            BoxShadow(
                              color: (widget.indicatorColor ??
                                      theme.colorScheme.primary)
                                  .withValues(alpha: 0.2),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // Navigation items
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(
                    widget.items.length,
                    (index) => _buildNavigationItem(
                      item: widget.items[index],
                      index: index,
                      isSelected: index == widget.currentIndex,
                      theme: theme,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationItem({
    required FloatingNavigationItem item,
    required int index,
    required bool isSelected,
    required ThemeData theme,
  }) {
    final selectedColor =
        widget.selectedItemColor ?? item.color ?? theme.colorScheme.primary;
    final unselectedColor = widget.unselectedItemColor ??
        theme.colorScheme.onSurface.withValues(alpha: 0.6);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handleTap(index),
          borderRadius: BorderRadius.circular(widget.borderRadius * 0.5),
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon with scale animation
                AnimatedScale(
                  scale: isSelected ? 1.1 : 1.0,
                  duration: widget.animationDuration,
                  curve: Curves.easeInOutCubic,
                  child: Icon(
                    isSelected ? (item.activeIcon ?? item.icon) : item.icon,
                    color: isSelected ? selectedColor : unselectedColor,
                    size: 28,
                  ),
                ),

                const SizedBox(height: 4),

                // Label with fade and slide animation
                AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.0,
                  duration: widget.animationDuration,
                  curve: Curves.easeInOutCubic,
                  child: AnimatedSlide(
                    offset: isSelected ? Offset.zero : const Offset(0, 0.5),
                    duration: widget.animationDuration,
                    curve: Curves.easeInOutCubic,
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selectedColor,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating Pill Navigation with Badge Support
///
/// Extended version with notification badges
class FloatingPillNavigationWithBadge extends StatelessWidget {
  const FloatingPillNavigationWithBadge({
    super.key,
    required this.items,
    required this.badges,
    required this.currentIndex,
    required this.onTap,
    this.badgeColor,
    this.badgeTextColor,
    this.showZeroBadge = false,
  });

  final List<FloatingNavigationItem> items;
  final List<int> badges; // Badge count for each item
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final bool showZeroBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        FloatingPillNavigation(
          items: items,
          currentIndex: currentIndex,
          onTap: onTap,
        ),

        // Badges overlay
        Positioned(
          left: 16.0,
          right: 16.0,
          bottom: 16.0 + MediaQuery.of(context).padding.bottom,
          child: IgnorePointer(
            child: SizedBox(
              height: 72.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(
                  items.length,
                  (index) {
                    final count = badges[index];
                    if (count == 0 && !showZeroBadge) {
                      return const Expanded(child: SizedBox.shrink());
                    }

                    return Expanded(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          margin: const EdgeInsets.only(top: 8, right: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor ?? theme.colorScheme.error,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: TextStyle(
                              color: badgeTextColor ?? Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
