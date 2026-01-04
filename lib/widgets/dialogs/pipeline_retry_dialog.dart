/// Pipeline Retry Dialog
/// Beautiful onboarding-style retry UI for pipeline failures
///
/// Shows:
/// - Which stage failed with error details
/// - Completed stages (preserved, won't re-run)
/// - Animated retry button to continue from failure point
/// - Option to start fresh or cancel
library;

import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/course_creation_progress.dart';
import '../../theme/app_theme.dart';

/// Data class to hold pipeline failure information
class PipelineFailureInfo {
  /// Unique job ID for resume capability
  final String? jobId;

  /// Stage ID where failure occurred (e.g., 'upload', 'timetable')
  final String failedStageId;

  /// Human-readable stage name
  final String failedStageName;

  /// Error message
  final String errorMessage;

  /// List of completed stage IDs (won't re-run on retry)
  final List<String> completedStages;

  /// Progress percentage when failure occurred
  final double progressAtFailure;

  /// Time elapsed before failure
  final Duration? elapsedTime;

  /// Can this pipeline be resumed from checkpoint?
  final bool canResume;

  const PipelineFailureInfo({
    this.jobId,
    required this.failedStageId,
    required this.failedStageName,
    required this.errorMessage,
    this.completedStages = const [],
    this.progressAtFailure = 0.0,
    this.elapsedTime,
    this.canResume = true,
  });

  /// Create from CourseCreationProgress
  factory PipelineFailureInfo.fromProgress(CourseCreationProgress progress,
      {String? jobId}) {
    final failedStageIndex = progress.currentStageIndex;
    final failedStage = CourseCreationProgress.allStages[failedStageIndex];

    // Get completed stages
    final completedStages = <String>[];
    for (int i = 0; i < failedStageIndex; i++) {
      if (progress.trackedStages[i].status == StageStatus.completed) {
        completedStages.add(CourseCreationProgress.allStages[i].id);
      }
    }

    return PipelineFailureInfo(
      jobId: jobId,
      failedStageId: failedStage.id,
      failedStageName: failedStage.title,
      errorMessage: progress.errorMessage ?? 'Unknown error occurred',
      completedStages: completedStages,
      progressAtFailure: progress.progress,
      elapsedTime: progress.elapsed,
      canResume: completedStages.isNotEmpty,
    );
  }

  /// Get friendly error description
  String get friendlyError {
    if (errorMessage.contains('permission-denied')) {
      return 'Permission denied. Please check your account.';
    }
    if (errorMessage.contains('network') ||
        errorMessage.contains('connection')) {
      return 'Network error. Please check your internet connection.';
    }
    if (errorMessage.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }
    if (errorMessage.length > 100) {
      return '${errorMessage.substring(0, 100)}...';
    }
    return errorMessage;
  }
}

/// Beautiful onboarding-style retry dialog
class PipelineRetryDialog extends StatefulWidget {
  final PipelineFailureInfo failureInfo;
  final VoidCallback onRetry;
  final VoidCallback? onStartFresh;
  final VoidCallback? onCancel;

  const PipelineRetryDialog({
    super.key,
    required this.failureInfo,
    required this.onRetry,
    this.onStartFresh,
    this.onCancel,
  });

  /// Show the dialog with a beautiful entrance animation
  static Future<void> show({
    required BuildContext context,
    required PipelineFailureInfo failureInfo,
    required VoidCallback onRetry,
    VoidCallback? onStartFresh,
    VoidCallback? onCancel,
  }) {
    HapticFeedback.mediumImpact();
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) {
        return PipelineRetryDialog(
          failureInfo: failureInfo,
          onRetry: onRetry,
          onStartFresh: onStartFresh,
          onCancel: onCancel,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<PipelineRetryDialog> createState() => _PipelineRetryDialogState();
}

class _PipelineRetryDialogState extends State<PipelineRetryDialog>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _shakeController;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    // Initial shake animation to draw attention
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _shakeController.forward();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _handleRetry() {
    HapticFeedback.mediumImpact();
    setState(() => _isRetrying = true);

    // Small delay for button animation
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onRetry();
    });
  }

  void _handleStartFresh() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    widget.onStartFresh?.call();
  }

  void _handleCancel() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.failureInfo;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dark gradient background matching onboarding theme
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0F172A), // Deep dark blue
                    const Color(0xFF1E293B), // Slate dark
                    colorScheme.primary.withValues(alpha: 0.15),
                    const Color(0xFF0F172A), // Deep dark blue
                  ],
                  stops: const [0.0, 0.3, 0.7, 1.0],
                ),
              ),
            ),
          ),

          // Blurred overlay for depth
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
              ),
            ),
          ),

          // Animated gradient accents
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ErrorGradientPainter(
                    pulse: _pulseController.value,
                    primaryColor: colorScheme.primary,
                  ),
                );
              },
            ),
          ),

          // Main content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Error icon with shake animation
                    _buildErrorIcon(),

                    const SizedBox(height: 24),

                    // Title
                    _buildTitle(),

                    const SizedBox(height: 16),

                    // Error details card
                    _buildErrorCard(),

                    const SizedBox(height: 24),

                    // Progress preserved info
                    if (info.completedStages.isNotEmpty)
                      _buildPreservedProgress(),

                    const SizedBox(height: 24),

                    // Stage timeline showing failure point
                    _buildStageTimeline(),

                    const SizedBox(height: 32),

                    // Action buttons
                    _buildActionButtons(),

                    const SizedBox(height: 16),

                    // Cancel link
                    if (widget.onCancel != null) _buildCancelLink(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorIcon() {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final shake = math.sin(_shakeController.value * math.pi * 4) * 5;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: child,
        );
      },
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.red.shade400,
              Colors.orange.shade600,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.4),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Pulsing ring
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                return Container(
                  width: 100 + (_pulseController.value * 20),
                  height: 100 + (_pulseController.value * 20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.red.withValues(
                          alpha: 0.3 - (_pulseController.value * 0.3)),
                      width: 3,
                    ),
                  ),
                );
              },
            ),
            // Icon
            const Icon(
              Icons.error_outline_rounded,
              size: 50,
              color: Colors.white,
            ),
          ],
        ),
      ),
    ).animate().scale(
          begin: const Offset(0, 0),
          end: const Offset(1, 1),
          duration: 500.ms,
          curve: Curves.elasticOut,
        );
  }

  Widget _buildTitle() {
    return Column(
      children: [
        const Text(
          'Oops! Something went wrong',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Failed at: ${widget.failureInfo.failedStageName}',
          style: TextStyle(
            color: Colors.orange.shade300,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildErrorCard() {
    final info = widget.failureInfo;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.red.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: Colors.red.shade300,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Error Details',
                style: TextStyle(
                  color: Colors.red.shade300,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            info.friendlyError,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (info.elapsedTime != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.timer_outlined, color: Colors.white38, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Failed after ${_formatDuration(info.elapsedTime!)}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 300.ms, duration: 400.ms)
        .slideY(begin: 0.2, end: 0, duration: 400.ms);
  }

  Widget _buildPreservedProgress() {
    final completedCount = widget.failureInfo.completedStages.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.green.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: Colors.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$completedCount ${completedCount == 1 ? 'stage' : 'stages'} completed',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your progress is saved! Retry will continue from where it stopped.',
                  style: TextStyle(
                    color: Colors.green.shade300,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 400.ms, duration: 400.ms)
        .slideX(begin: -0.2, end: 0, duration: 400.ms);
  }

  Widget _buildStageTimeline() {
    final allStages = CourseCreationProgress.allStages;
    final completed = widget.failureInfo.completedStages;
    final failedId = widget.failureInfo.failedStageId;

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: allStages.length,
        itemBuilder: (context, index) {
          final stage = allStages[index];
          final isCompleted = completed.contains(stage.id);
          final isFailed = stage.id == failedId;
          final isPending = !isCompleted && !isFailed;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Stage indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? Colors.green
                        : isFailed
                            ? Colors.red.shade400
                            : Colors.white.withValues(alpha: 0.1),
                    border: Border.all(
                      color: isFailed
                          ? Colors.red
                          : isCompleted
                              ? Colors.green
                              : Colors.white24,
                      width: isFailed ? 3 : 1,
                    ),
                    boxShadow: isFailed
                        ? [
                            BoxShadow(
                              color: Colors.red.withValues(alpha: 0.5),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : isFailed
                            ? const Icon(Icons.close,
                                color: Colors.white, size: 20)
                            : Text(
                                stage.emoji,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isPending ? Colors.white38 : null,
                                ),
                              ),
                  ),
                ),
                const SizedBox(height: 8),
                // Stage name
                SizedBox(
                  width: 55,
                  child: Text(
                    stage.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isFailed
                          ? Colors.red.shade300
                          : isCompleted
                              ? Colors.green.shade300
                              : Colors.white38,
                      fontSize: 10,
                      fontWeight:
                          isFailed ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          )
              .animate(delay: Duration(milliseconds: 100 * index))
              .fadeIn(duration: 300.ms)
              .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1, 1),
                  duration: 300.ms);
        },
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Primary retry button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isRetrying ? null : _handleRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 8,
              shadowColor: AppTheme.primaryColor.withValues(alpha: 0.5),
            ),
            child: _isRetrying
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text('Resuming...'),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.refresh_rounded, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        widget.failureInfo.canResume
                            ? 'Continue from ${widget.failureInfo.failedStageName}'
                            : 'Try Again',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        )
            .animate()
            .fadeIn(delay: 500.ms, duration: 400.ms)
            .slideY(begin: 0.3, end: 0, duration: 400.ms),

        // Start fresh button (secondary)
        if (widget.onStartFresh != null &&
            widget.failureInfo.completedStages.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: _handleStartFresh,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.restart_alt_rounded,
                    size: 18, color: Colors.white54),
                const SizedBox(width: 8),
                const Text(
                  'Start from beginning',
                  style: TextStyle(fontSize: 14),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 600.ms, duration: 400.ms),
        ],
      ],
    );
  }

  Widget _buildCancelLink() {
    return TextButton(
      onPressed: _handleCancel,
      style: TextButton.styleFrom(
        foregroundColor: Colors.white38,
      ),
      child: const Text(
        'Cancel and go back',
        style: TextStyle(fontSize: 13),
      ),
    ).animate().fadeIn(delay: 700.ms, duration: 400.ms);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes > 0) {
      return '$minutes min ${seconds}s';
    }
    return '${seconds}s';
  }
}

/// Custom painter for error gradient background with theme colors
class _ErrorGradientPainter extends CustomPainter {
  final double pulse;
  final Color primaryColor;

  _ErrorGradientPainter({
    required this.pulse,
    this.primaryColor = Colors.teal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.3);
    final radius = size.width * 0.6 + (pulse * 50);

    // Use a blend of error red with primary theme color for visual continuity
    final gradient = RadialGradient(
      colors: [
        Colors.red.withValues(alpha: 0.12 + (pulse * 0.08)),
        primaryColor.withValues(alpha: 0.06),
        Colors.transparent,
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(
        Rect.fromCircle(center: center, radius: radius),
      );

    canvas.drawCircle(center, radius, paint);

    // Add subtle secondary accent glow
    final bottomCenter = Offset(size.width * 0.7, size.height * 0.8);
    final bottomRadius = size.width * 0.4 + (pulse * 30);

    final bottomGradient = RadialGradient(
      colors: [
        primaryColor.withValues(alpha: 0.08 + (pulse * 0.05)),
        Colors.transparent,
      ],
      stops: const [0.0, 1.0],
    );

    final bottomPaint = Paint()
      ..shader = bottomGradient.createShader(
        Rect.fromCircle(center: bottomCenter, radius: bottomRadius),
      );

    canvas.drawCircle(bottomCenter, bottomRadius, bottomPaint);
  }

  @override
  bool shouldRepaint(_ErrorGradientPainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.primaryColor != primaryColor;
}
