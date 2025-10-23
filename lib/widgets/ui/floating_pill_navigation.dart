import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter;
import '../../utils/micro_interactions.dart';

/// Floating pill navigation item data model
class FloatingPillNavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color color;
  final int? badgeCount;

  const FloatingPillNavigationItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.color,
    this.badgeCount,
  });
}

/// Modern floating pill navigation bar with glassmorphism
class FloatingPillNavigation extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final List<FloatingPillNavigationItem> items;
  final double height;
  final double horizontalPadding;
  final double bottomPadding;

  const FloatingPillNavigation({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.items,
    this.height = 70,
    this.horizontalPadding = 16,
    this.bottomPadding = 16,
  });

  @override
  State<FloatingPillNavigation> createState() => _FloatingPillNavigationState();
}

class _FloatingPillNavigationState extends State<FloatingPillNavigation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FloatingPillNavigation oldWidget) {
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
        borderRadius: BorderRadius.circular(35),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(35),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Morphing indicator
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final itemWidth =
                        MediaQuery.of(context).size.width / widget.items.length;

                    return Positioned(
                      left: itemWidth * widget.currentIndex + itemWidth * 0.15,
                      top: 8,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOutCubic,
                        width: itemWidth * 0.7,
                        height: widget.height - 16,
                        decoration: BoxDecoration(
                          color: widget.items[widget.currentIndex].color
                              .withValues(alpha: 0.2),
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
                        MicroInteractions.haptic(HapticFeedbackType.selection);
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
    required FloatingPillNavigationItem item,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon with badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Icon with scale animation
                  AnimatedScale(
                    scale: isSelected ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isSelected ? item.activeIcon : item.icon,
                      color: isSelected
                          ? item.color
                          : Colors.white.withValues(alpha: 0.6),
                      size: 28,
                    ),
                  ),

                  // Badge
                  if (item.badgeCount != null && item.badgeCount! > 0)
                    Positioned(
                      right: -8,
                      top: -8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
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
                          item.badgeCount! > 99 ? '99+' : '${item.badgeCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 4),

              // Label with fade animation
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.6,
                duration: const Duration(milliseconds: 200),
                child: AnimatedSlide(
                  offset: isSelected ? Offset.zero : const Offset(0, 0.2),
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: isSelected
                          ? item.color
                          : Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
