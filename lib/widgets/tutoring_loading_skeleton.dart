import 'package:flutter/material.dart';
import '../widgets/ui/glass_card.dart';

/// ✅ SOLUTION 5: Loading skeleton for AI tutoring responses
/// Provides better perceived performance while waiting for AI response
class TutoringLoadingSkeleton extends StatefulWidget {
  const TutoringLoadingSkeleton({super.key});

  @override
  State<TutoringLoadingSkeleton> createState() =>
      _TutoringLoadingSkeletonState();
}

class _TutoringLoadingSkeletonState extends State<TutoringLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // AI Avatar and Label
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Colors.blue.withValues(alpha: 0.3),
                          Colors.purple.withValues(alpha: 0.3),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _SkeletonBox(width: 100, height: 16),
                ],
              ),
              const SizedBox(height: 16),

              // Response skeleton
              GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Typing indicator
                      Row(
                        children: [
                          Icon(Icons.auto_awesome,
                              color: Colors.blue.withValues(alpha: 0.5), size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'AI is thinking...',
                            style: glassTextStyle(
                              const TextStyle(fontSize: 12),
                            ).copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Response lines
                      _SkeletonBox(width: double.infinity, height: 14),
                      const SizedBox(height: 8),
                      _SkeletonBox(width: double.infinity, height: 14),
                      const SizedBox(height: 8),
                      _SkeletonBox(width: 250, height: 14),
                      const SizedBox(height: 16),

                      // Explanation section
                      _SkeletonBox(width: 120, height: 12),
                      const SizedBox(height: 8),
                      _SkeletonBox(width: double.infinity, height: 12),
                      const SizedBox(height: 6),
                      _SkeletonBox(width: double.infinity, height: 12),
                      const SizedBox(height: 6),
                      _SkeletonBox(width: 200, height: 12),
                      const SizedBox(height: 16),

                      // Examples section
                      _SkeletonBox(width: 100, height: 12),
                      const SizedBox(height: 8),
                      _buildExampleSkeleton(),
                      const SizedBox(height: 6),
                      _buildExampleSkeleton(),
                      const SizedBox(height: 6),
                      _buildExampleSkeleton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExampleSkeleton() {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
        const SizedBox(width: 8),
        _SkeletonBox(width: 180, height: 10),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;

  const _SkeletonBox({
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.1),
            Colors.white.withValues(alpha: 0.2),
            Colors.white.withValues(alpha: 0.1),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
    );
  }
}

/// Compact loading skeleton for inline use
class CompactLoadingSkeleton extends StatelessWidget {
  const CompactLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Generating response...',
          style: glassTextStyle(
            const TextStyle(fontSize: 14),
          ).copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}
