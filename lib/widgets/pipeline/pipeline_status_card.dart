import 'package:flutter/material.dart';
import 'dart:ui';
import '../../services/pipeline_state_service.dart';

/// Beautiful, styled pipeline status card widget
///
/// Shows:
/// - Current progress with animated progress bar
/// - Stage information with icons
/// - Error state with retry button
/// - Success celebration
class PipelineStatusCard extends StatelessWidget {
  final PipelineJobData job;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final VoidCallback? onDismiss;
  final VoidCallback? onViewCourse;

  const PipelineStatusCard({
    super.key,
    required this.job,
    this.onRetry,
    this.onCancel,
    this.onDismiss,
    this.onViewCourse,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: _getBackgroundGradient(),
        boxShadow: [
          BoxShadow(
            color: _getShadowColor().withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context),
                const SizedBox(height: 16),
                _buildProgressSection(context),
                if (job.status == PipelineStatus.error) ...[
                  const SizedBox(height: 16),
                  _buildErrorSection(context),
                ],
                if (job.status == PipelineStatus.completed) ...[
                  const SizedBox(height: 16),
                  _buildSuccessSection(context),
                ],
                const SizedBox(height: 16),
                _buildActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Center(
            child: Text(
              _getStatusEmoji(),
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                job.documentName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                job.examSubject,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        _buildStatusBadge(context),
      ],
    );
  }

  Widget _buildStatusBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getStatusBadgeColor().withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _getStatusBadgeColor().withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Text(
        _getStatusText(),
        style: TextStyle(
          color: _getStatusBadgeColor(),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _getStageDisplayName(job.currentStage),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '${(job.progress * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            // Background track
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            // Progress fill
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              height: 8,
              width: MediaQuery.of(context).size.width * job.progress * 0.8,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _getProgressGradientColors(),
                ),
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: _getProgressGradientColors()
                        .first
                        .withValues(alpha: 0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (job.detail != null) ...[
          const SizedBox(height: 8),
          Text(
            job.detail!,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
        ],
        // Stage indicators
        const SizedBox(height: 12),
        _buildStageIndicators(),
      ],
    );
  }

  Widget _buildStageIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: PipelineStateService.pipelineStages.map((stage) {
        final stageIndex = PipelineStateService.pipelineStages.indexOf(stage);
        final isCompleted = job.completedStages.contains(stage);
        final isCurrent = job.currentStage == stage;
        final isError = job.status == PipelineStatus.error && isCurrent;

        return Tooltip(
          message: _getStageDisplayName(stage),
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isError
                  ? Colors.red.withValues(alpha: 0.3)
                  : isCompleted
                      ? Colors.green.withValues(alpha: 0.3)
                      : isCurrent
                          ? Colors.blue.withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: isError
                    ? Colors.red
                    : isCompleted
                        ? Colors.green
                        : isCurrent
                            ? Colors.blue
                            : Colors.white.withValues(alpha: 0.3),
                width: isCurrent ? 2 : 1,
              ),
            ),
            child: Center(
              child: isError
                  ? const Icon(Icons.close, size: 14, color: Colors.red)
                  : isCompleted
                      ? const Icon(Icons.check, size: 14, color: Colors.green)
                      : Text(
                          '${stageIndex + 1}',
                          style: TextStyle(
                            color: isCurrent
                                ? Colors.blue
                                : Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildErrorSection(BuildContext context) {
    final error = job.lastError;
    if (error == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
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
              Text(
                error.errorIcon,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Something went wrong',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      error.userFriendlyMessage,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (error.isRetryable) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 6),
                Text(
                  'Retry attempt ${job.retryCount}/${PipelineStateService.maxRetries}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSuccessSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.green.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Course Ready!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${job.result?['lessonsCreated'] ?? 0} lessons • '
                  '${job.result?['flashcardsGenerated'] ?? 0} flashcards • '
                  '${job.result?['diagramsGenerated'] ?? 0} diagrams',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    if (job.status == PipelineStatus.completed) {
      return Row(
        children: [
          Expanded(
            child: _buildActionButton(
              label: 'Start Studying',
              icon: Icons.school,
              onTap: onViewCourse,
              isPrimary: true,
            ),
          ),
          const SizedBox(width: 12),
          _buildIconButton(
            icon: Icons.close,
            onTap: onDismiss,
          ),
        ],
      );
    }

    if (job.status == PipelineStatus.error) {
      return Row(
        children: [
          if (job.lastError?.isRetryable ?? true) ...[
            Expanded(
              child: _buildActionButton(
                label: 'Retry',
                icon: Icons.refresh,
                onTap: onRetry,
                isPrimary: true,
              ),
            ),
            const SizedBox(width: 12),
          ],
          _buildIconButton(
            icon: Icons.close,
            onTap: onCancel,
            isDestructive: true,
          ),
        ],
      );
    }

    // In progress - show cancel option
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Processing...',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildIconButton(
          icon: Icons.close,
          onTap: onCancel,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool isPrimary = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isPrimary
                ? LinearGradient(
                    colors: [
                      Colors.blue.shade400,
                      Colors.blue.shade600,
                    ],
                  )
                : null,
            color: isPrimary ? null : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: isPrimary
                ? null
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isDestructive
                ? Colors.red.withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDestructive
                  ? Colors.red.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: isDestructive
                ? Colors.red.shade300
                : Colors.white.withValues(alpha: 0.8),
            size: 20,
          ),
        ),
      ),
    );
  }

  // Helper methods
  String _getStatusEmoji() {
    switch (job.status) {
      case PipelineStatus.pending:
        return '📄';
      case PipelineStatus.inProgress:
        return '⚡';
      case PipelineStatus.error:
        return '⚠️';
      case PipelineStatus.completed:
        return '🎉';
      case PipelineStatus.failed:
        return '💔';
      case PipelineStatus.cancelled:
        return '🚫';
    }
  }

  String _getStatusText() {
    switch (job.status) {
      case PipelineStatus.pending:
        return 'Queued';
      case PipelineStatus.inProgress:
        return 'Processing';
      case PipelineStatus.error:
        return 'Error';
      case PipelineStatus.completed:
        return 'Completed';
      case PipelineStatus.failed:
        return 'Failed';
      case PipelineStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _getStatusBadgeColor() {
    switch (job.status) {
      case PipelineStatus.pending:
        return Colors.orange;
      case PipelineStatus.inProgress:
        return Colors.blue;
      case PipelineStatus.error:
        return Colors.red;
      case PipelineStatus.completed:
        return Colors.green;
      case PipelineStatus.failed:
        return Colors.red.shade700;
      case PipelineStatus.cancelled:
        return Colors.grey;
    }
  }

  LinearGradient _getBackgroundGradient() {
    switch (job.status) {
      case PipelineStatus.error:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.red.shade900.withValues(alpha: 0.8),
            Colors.red.shade800.withValues(alpha: 0.6),
          ],
        );
      case PipelineStatus.completed:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.green.shade900.withValues(alpha: 0.8),
            Colors.green.shade800.withValues(alpha: 0.6),
          ],
        );
      default:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade900.withValues(alpha: 0.8),
            Colors.purple.shade900.withValues(alpha: 0.6),
          ],
        );
    }
  }

  Color _getShadowColor() {
    switch (job.status) {
      case PipelineStatus.error:
        return Colors.red;
      case PipelineStatus.completed:
        return Colors.green;
      default:
        return Colors.blue;
    }
  }

  List<Color> _getProgressGradientColors() {
    switch (job.status) {
      case PipelineStatus.error:
        return [Colors.red.shade400, Colors.red.shade600];
      case PipelineStatus.completed:
        return [Colors.green.shade400, Colors.green.shade600];
      default:
        return [Colors.blue.shade400, Colors.purple.shade400];
    }
  }

  String _getStageDisplayName(String stage) {
    switch (stage) {
      case 'upload':
        return '📤 Upload';
      case 'analyze':
        return '🔍 Analyze';
      case 'course':
        return '📚 Course';
      case 'timetable':
        return '📅 Schedule';
      case 'flashcards':
        return '🎴 Flashcards';
      case 'diagrams':
        return '🎨 Diagrams';
      case 'spaced_rep':
        return '🧠 FSRS';
      case 'finalize':
        return '✅ Finalize';
      default:
        return stage;
    }
  }
}

/// Minimalist notification banner for pipeline updates
class PipelineNotificationBanner extends StatelessWidget {
  final PipelineJobData job;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const PipelineNotificationBanner({
    super.key,
    required this.job,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _getBackgroundColor().withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(_getEmoji(), style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _getTitle(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      _getSubtitle(),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (job.status == PipelineStatus.inProgress) ...[
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    value: job.progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
              if (onDismiss != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.close,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                  onPressed: onDismiss,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (job.status) {
      case PipelineStatus.error:
        return Colors.red.shade700;
      case PipelineStatus.completed:
        return Colors.green.shade700;
      default:
        return Colors.blue.shade700;
    }
  }

  String _getEmoji() {
    switch (job.status) {
      case PipelineStatus.error:
        return job.lastError?.errorIcon ?? '⚠️';
      case PipelineStatus.completed:
        return '🎉';
      case PipelineStatus.inProgress:
        return '⚡';
      default:
        return '📄';
    }
  }

  String _getTitle() {
    switch (job.status) {
      case PipelineStatus.error:
        return 'Course generation paused';
      case PipelineStatus.completed:
        return 'Your course is ready!';
      case PipelineStatus.inProgress:
        return 'Creating your course...';
      default:
        return job.documentName;
    }
  }

  String _getSubtitle() {
    switch (job.status) {
      case PipelineStatus.error:
        return 'Tap to retry from ${job.currentStage}';
      case PipelineStatus.completed:
        return 'Tap to start studying';
      case PipelineStatus.inProgress:
        return '${(job.progress * 100).toInt()}% - ${job.detail ?? job.currentStage}';
      default:
        return job.examSubject;
    }
  }
}
