/// **Pipeline Progress Widget**
///
/// Real-time progress indicator for ContentToFlashcardPipelineService.
/// Displays current stage, progress percentage, and status message.
///
/// Stages:
/// 1. extracting (10%) - Extracting text from document
/// 2. analyzing (30%) - AI is analyzing your content
/// 3. generating (50%) - Generating flashcards
/// 4. scheduling (70%) - Creating smart timetable
/// 5. delivering (90%) - Scheduling notifications
/// 6. completed (100%) - Pipeline complete!
library;

import 'package:flutter/material.dart';
import 'package:flaire/models/pipeline_progress.dart';
import 'package:flaire/theme/app_theme.dart';

class PipelineProgressWidget extends StatelessWidget {
  final PipelineProgress progress;
  final bool isCompact;

  const PipelineProgressWidget({
    super.key,
    required this.progress,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return _buildCompactView(context);
    }
    return _buildFullView(context);
  }

  Widget _buildFullView(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                _buildStageIcon(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStageName(),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        progress.message,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(progress.progress * 100).toInt()}%',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.progress,
                minHeight: 12,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress.stage == PipelineStage.completed
                      ? Colors.green
                      : AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Stage Details
            if (progress.stage != PipelineStage.completed) ...[
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Processing...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Complete!',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompactView(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildStageIcon(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _getStageName(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                '${(progress.progress * 100).toInt()}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.progress,
              minHeight: 6,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                progress.stage == PipelineStage.completed
                    ? Colors.green
                    : AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageIcon() {
    IconData icon;
    Color color;

    switch (progress.stage) {
      case PipelineStage.extracting:
        icon = Icons.description;
        color = Colors.blue;
        break;
      case PipelineStage.analyzing:
        icon = Icons.auto_awesome;
        color = Colors.purple;
        break;
      case PipelineStage.generating:
        icon = Icons.style;
        color = Colors.orange;
        break;
      case PipelineStage.scheduling:
        icon = Icons.calendar_month;
        color = Colors.teal;
        break;
      case PipelineStage.delivering:
        icon = Icons.notifications_active;
        color = Colors.indigo;
        break;
      case PipelineStage.completed:
        icon = Icons.check_circle;
        color = Colors.green;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  String _getStageName() {
    switch (progress.stage) {
      case PipelineStage.extracting:
        return 'Extracting Content';
      case PipelineStage.analyzing:
        return 'AI Analysis';
      case PipelineStage.generating:
        return 'Generating Flashcards';
      case PipelineStage.scheduling:
        return 'Creating Timetable';
      case PipelineStage.delivering:
        return 'Scheduling Delivery';
      case PipelineStage.completed:
        return 'Complete!';
    }
  }
}

/// **Pipeline Progress Dialog**
///
/// Shows pipeline progress in a dialog with real-time updates.
class PipelineProgressDialog extends StatelessWidget {
  final Stream<PipelineProgress> progressStream;
  final VoidCallback? onComplete;

  const PipelineProgressDialog({
    super.key,
    required this.progressStream,
    this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: StreamBuilder<PipelineProgress>(
          stream: progressStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Initializing...'),
                ],
              );
            }

            final progress = snapshot.data!;

            // Auto-close on complete
            if (progress.stage == PipelineStage.completed) {
              Future.delayed(const Duration(seconds: 2), () {
                if (context.mounted) {
                  Navigator.of(context).pop();
                  onComplete?.call();
                }
              });
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PipelineProgressWidget(progress: progress),
                if (progress.stage != PipelineStage.completed) ...[
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Show the dialog and return when complete
  static Future<void> show(
    BuildContext context,
    Stream<PipelineProgress> progressStream,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PipelineProgressDialog(
        progressStream: progressStream,
      ),
    );
  }
}
