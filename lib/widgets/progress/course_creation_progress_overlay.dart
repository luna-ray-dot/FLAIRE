/// Course Creation Progress Overlay
/// A beautiful, detailed progress UI for course creation pipeline
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'dart:math' as math;
import '../../models/course_creation_progress.dart';
import '../../theme/app_theme.dart';

/// Beautiful full-screen progress overlay for course creation
class CourseCreationProgressOverlay extends StatefulWidget {
  final CourseCreationProgress progress;
  final VoidCallback? onCancel;

  const CourseCreationProgressOverlay({
    super.key,
    required this.progress,
    this.onCancel,
  });

  @override
  State<CourseCreationProgressOverlay> createState() =>
      _CourseCreationProgressOverlayState();
}

class _CourseCreationProgressOverlayState
    extends State<CourseCreationProgressOverlay> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) {
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              // Blurred background
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.85),
                  ),
                ),
              ),

              // Animated gradient background
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _rotateController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _GradientBackgroundPainter(
                        progress: widget.progress.progress,
                        rotation: _rotateController.value * 2 * math.pi,
                      ),
                    );
                  },
                ),
              ),

              // Main content
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              children: [
                                const SizedBox(height: 12),

                                // Header with animated icon
                                _buildHeader(),

                                const SizedBox(height: 24),

                                // Main progress circle
                                _buildProgressCircle(),

                                const SizedBox(height: 24),

                                // Current stage info
                                _buildCurrentStageInfo(),

                                const SizedBox(height: 16),

                                // Stats cards
                                if (widget.progress.currentStageIndex >= 4)
                                  _buildStatsCards(),

                                const Spacer(),

                                // Stage timeline
                                _buildStageTimeline(),

                                const SizedBox(height: 16),

                                // Cancel button
                                if (widget.onCancel != null)
                                  _buildCancelButton(),

                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // Animated emoji
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final scale = 1.0 + (_pulseController.value * 0.1);
            return Transform.scale(
              scale: scale,
              child: Text(
                widget.progress.currentStage.emoji,
                style: const TextStyle(fontSize: 44),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Text(
          'Creating Your Study Plan',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.timer_outlined, color: Colors.white60, size: 16),
            const SizedBox(width: 6),
            Text(
              widget.progress.elapsedFormatted,
              style: TextStyle(
                color: Colors.white60,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: -0.2, end: 0, duration: 400.ms);
  }

  Widget _buildProgressCircle() {
    final progress = widget.progress.progress;
    final percent = widget.progress.progressPercent;

    return SizedBox(
      width: 160,
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated ring background
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              return CustomPaint(
                size: const Size(160, 160),
                painter: _ProgressRingPainter(
                  progress: progress,
                  wavePhase: _waveController.value * 2 * math.pi,
                  color: AppTheme.primaryColor,
                ),
              );
            },
          ),

          // Inner content
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Percentage
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: percent),
                  duration: const Duration(milliseconds: 500),
                  builder: (context, value, _) {
                    return Text(
                      '$value%',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                ),
                Text(
                  'Complete',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1, 1),
          duration: 600.ms,
          curve: Curves.elasticOut,
        );
  }

  Widget _buildCurrentStageInfo() {
    final stage = widget.progress.currentStage;
    final detail = widget.progress.currentDetail;
    final subStage = widget.progress.currentSubStage;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Stage title
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(stage.emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stage.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      stage.description,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (subStage.isNotEmpty || detail.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 12),

            // Current action
            Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    subStage.isNotEmpty ? subStage : detail,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 1500.ms, color: Colors.white24),
          ],
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 200.ms, duration: 400.ms)
        .slideY(begin: 0.2, end: 0, duration: 400.ms);
  }

  Widget _buildStatsCards() {
    final p = widget.progress;

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            emoji: '📚',
            label: 'Lessons',
            value: '${p.completedLessons}/${p.totalLessons}',
            progress:
                p.totalLessons > 0 ? p.completedLessons / p.totalLessons : 0,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            emoji: '🎴',
            label: 'Flashcards',
            value: '${p.generatedFlashcards}',
            progress: p.totalFlashcards > 0
                ? p.generatedFlashcards / p.totalFlashcards
                : 0,
          ),
        ),
        if (p.totalDiagrams > 0) ...[
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              emoji: '🎨',
              label: 'Diagrams',
              value: '${p.generatedDiagrams}/${p.totalDiagrams}',
              progress: p.generatedDiagrams / p.totalDiagrams,
            ),
          ),
        ],
      ],
    ).animate().fadeIn(delay: 400.ms, duration: 400.ms);
  }

  Widget _buildStageTimeline() {
    final stages = widget.progress.trackedStages;

    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: stages.length,
        itemBuilder: (context, index) {
          final tracked = stages[index];
          final isActive = tracked.status == StageStatus.inProgress;
          final isCompleted = tracked.status == StageStatus.completed;
          final isPending = tracked.status == StageStatus.pending;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Stage indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? AppTheme.primaryColor
                        : isActive
                            ? AppTheme.primaryColor.withValues(alpha: 0.3)
                            : Colors.white.withValues(alpha: 0.1),
                    border: Border.all(
                      color: isActive
                          ? AppTheme.primaryColor
                          : isCompleted
                              ? AppTheme.primaryColor
                              : Colors.white24,
                      width: isActive ? 2 : 1,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color:
                                  AppTheme.primaryColor.withValues(alpha: 0.5),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : Text(
                            tracked.stage.emoji,
                            style: TextStyle(
                              fontSize: 14,
                              color: isPending ? Colors.white38 : null,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                // Stage name
                SizedBox(
                  width: 50,
                  child: Text(
                    tracked.stage.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isActive
                          ? Colors.white
                          : isPending
                              ? Colors.white38
                              : Colors.white70,
                      fontSize: 9,
                      fontWeight:
                          isActive ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ).animate(delay: (index * 50).ms).fadeIn().slideX(begin: 0.2);
        },
      ),
    );
  }

  Widget _buildCancelButton() {
    return TextButton.icon(
      onPressed: widget.onCancel,
      icon: Icon(
        Icons.cancel_outlined,
        color: Colors.white.withValues(alpha: 0.6),
      ),
      label: Text(
        'Cancel',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}

/// Stat card widget
class _StatCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final double progress;

  const _StatCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for animated gradient background
class _GradientBackgroundPainter extends CustomPainter {
  final double progress;
  final double rotation;

  _GradientBackgroundPainter({
    required this.progress,
    required this.rotation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.6;

    final gradient = SweepGradient(
      center: Alignment.center,
      startAngle: rotation,
      endAngle: rotation + math.pi * 2,
      colors: [
        AppTheme.primaryColor.withValues(alpha: 0.1),
        Colors.purple.withValues(alpha: 0.05),
        AppTheme.primaryColor.withValues(alpha: 0.1),
        Colors.blue.withValues(alpha: 0.05),
        AppTheme.primaryColor.withValues(alpha: 0.1),
      ],
    );

    final paint = Paint()
      ..shader = gradient.createShader(
        Rect.fromCircle(center: center, radius: radius),
      );

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientBackgroundPainter oldDelegate) {
    return oldDelegate.rotation != rotation;
  }
}

/// Custom painter for progress ring with wave effect
class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color color;

  _ProgressRingPainter({
    required this.progress,
    required this.wavePhase,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final strokeWidth = 12.0;

    // Background ring
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.white.withValues(alpha: 0.1);

    canvas.drawCircle(center, radius, bgPaint);

    // Progress ring with gradient
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
          color.withValues(alpha: 0.5),
          color,
          color.withValues(alpha: 0.8),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    // Glow effect at the end
    if (progress > 0) {
      final endAngle = -math.pi / 2 + sweepAngle;
      final glowX = center.dx + radius * math.cos(endAngle);
      final glowY = center.dy + radius * math.sin(endAngle);

      final glowPaint = Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(Offset(glowX, glowY), 8, glowPaint);

      // Solid dot
      final dotPaint = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(glowX, glowY), 5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.wavePhase != wavePhase;
  }
}
