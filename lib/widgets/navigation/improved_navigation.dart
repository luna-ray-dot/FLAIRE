import 'package:flutter/material.dart';
import '../../theme/flaire_design_system.dart';
import '../../theme/flaire_design_helpers.dart';
import 'dart:ui' show ImageFilter;

/// Improved Navigation System for FLAIRE
///
/// Simplified from 5 tabs to 4 tabs for better UX
/// - Dashboard (Home)
/// - Study
/// - AI Assistant (combined Tutor + smart features)
/// - Profile (includes Social)

class ImprovedFloatingPillNavigation extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final List<ImprovedNavigationItem> items;
  final double height;
  final double horizontalPadding;
  final double bottomPadding;

  const ImprovedFloatingPillNavigation({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.items,
    this.height = 70,
    this.horizontalPadding = 16,
    this.bottomPadding = 16,
  });

  @override
  State<ImprovedFloatingPillNavigation> createState() =>
      _ImprovedFloatingPillNavigationState();
}

class _ImprovedFloatingPillNavigationState
    extends State<ImprovedFloatingPillNavigation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: FlaireAnimations.normal,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ImprovedFloatingPillNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: widget.horizontalPadding,
        right: widget.horizontalPadding,
        bottom: widget.bottomPadding,
      ),
      child: ClipRRect(
        borderRadius: FlaireBorderRadius.fullRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? FlaireColors.surfaceDark.withValues(alpha: 0.9)
                  : FlaireColors.white.withValues(alpha: 0.9),
              borderRadius: FlaireBorderRadius.fullRadius,
              border: Border.all(
                color: context.isDarkMode
                    ? FlaireColors.borderDark.withValues(alpha: 0.3)
                    : FlaireColors.border.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: FlaireElevation.shadowLg,
            ),
            child: Stack(
              children: [
                // Animated indicator
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final itemWidth =
                        MediaQuery.of(context).size.width / widget.items.length;

                    return Positioned(
                      left: itemWidth * widget.currentIndex + itemWidth * 0.15,
                      top: 8,
                      child: AnimatedContainer(
                        duration: FlaireAnimations.normal,
                        curve: Curves.easeInOutCubic,
                        width: itemWidth * 0.7,
                        height: widget.height - 16,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              widget.items[widget.currentIndex].color
                                  .withValues(alpha: 0.2),
                              widget.items[widget.currentIndex].color
                                  .withValues(alpha: 0.1),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(30),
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
                      isSelected: widget.currentIndex == index,
                      onTap: () {
                        widget.onIndexChanged(index);
                      },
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
    required ImprovedNavigationItem item,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        label: item.label,
        hint: 'Navigate to ${item.label}',
        selected: isSelected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: FlaireSpacing.sm),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon with badge and animation
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.15 : 1.0,
                      duration: FlaireAnimations.fast,
                      child: Icon(
                        isSelected ? item.activeIcon : item.icon,
                        color: isSelected
                            ? item.color
                            : FlaireColorHelpers.textSecondary(context),
                        size: FlaireIconSizes.lg,
                      ),
                    ),

                    // Badge
                    if (item.badgeCount != null && item.badgeCount! > 0)
                      Positioned(
                        right: -8,
                        top: -8,
                        child: Container(
                          padding: EdgeInsets.all(FlaireSpacing.xs),
                          decoration: BoxDecoration(
                            color: FlaireColors.error,
                            borderRadius: FlaireBorderRadius.fullRadius,
                            border: Border.all(
                              color: context.isDarkMode
                                  ? FlaireColors.surfaceDark
                                  : FlaireColors.white,
                              width: 2,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            item.badgeCount! > 99
                                ? '99+'
                                : item.badgeCount.toString(),
                            style: FlaireTypography.labelSmall.copyWith(
                              color: FlaireColors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),

                SizedBox(height: FlaireSpacing.xxs),

                // Label
                AnimatedDefaultTextStyle(
                  duration: FlaireAnimations.fast,
                  style: FlaireTypography.labelSmall.copyWith(
                    color: isSelected
                        ? item.color
                        : FlaireColorHelpers.textSecondary(context),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

/// Navigation item model
class ImprovedNavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color color;
  final int? badgeCount;

  const ImprovedNavigationItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.color,
    this.badgeCount,
  });
}

/// Predefined navigation items for FLAIRE
class FlaireNavigationItems {
  FlaireNavigationItems._();

  static const List<ImprovedNavigationItem> items = [
    ImprovedNavigationItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: 'Dashboard',
      color: FlaireColors.primary,
    ),
    ImprovedNavigationItem(
      icon: Icons.school_outlined,
      activeIcon: Icons.school,
      label: 'Study',
      color: FlaireColors.secondary,
    ),
    ImprovedNavigationItem(
      icon: Icons.psychology_outlined,
      activeIcon: Icons.psychology,
      label: 'AI Help',
      color: FlaireColors.accent,
    ),
    ImprovedNavigationItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Profile',
      color: FlaireColors.info,
    ),
  ];
}
