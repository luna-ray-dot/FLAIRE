import 'package:flutter/material.dart';
import '../screens/timetable/conflict_resolution_screen.dart';

/// MEDIUM #3: Visual Timetable Conflict Highlighting
///
/// Provides visual indicators for scheduling conflicts in timetables.
/// Features:
/// - Red warning badge for conflicts
/// - Detailed conflict info on tap
/// - Animated pulse effect for attention
/// - Different severity levels (warning, error, critical)

enum ConflictSeverity {
  warning, // Minor overlap, can be adjusted
  error, // Significant overlap, needs attention
  critical, // Complete overlap, must be resolved
}

class TimetableConflictData {
  final String conflictId;
  final ConflictSeverity severity;
  final String description;
  final String? resolutionSuggestion;
  final List<String> conflictingLessonIds;
  final DateTime? conflictTime;

  const TimetableConflictData({
    required this.conflictId,
    required this.severity,
    required this.description,
    this.resolutionSuggestion,
    required this.conflictingLessonIds,
    this.conflictTime,
  });
}

/// Visual indicator badge for conflicts
class ConflictIndicatorBadge extends StatelessWidget {
  final ConflictSeverity severity;
  final int conflictCount;
  final VoidCallback? onTap;
  final bool animated;

  const ConflictIndicatorBadge({
    super.key,
    required this.severity,
    this.conflictCount = 1,
    this.onTap,
    this.animated = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getColor(severity);
    final icon = _getIcon(severity);

    Widget badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          if (conflictCount > 1) ...[
            const SizedBox(width: 4),
            Text(
              '$conflictCount',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );

    if (animated) {
      badge = _AnimatedPulse(child: badge);
    }

    if (onTap != null) {
      badge = GestureDetector(
        onTap: onTap,
        child: badge,
      );
    }

    return badge;
  }

  Color _getColor(ConflictSeverity severity) {
    switch (severity) {
      case ConflictSeverity.warning:
        return Colors.orange;
      case ConflictSeverity.error:
        return Colors.red.shade600;
      case ConflictSeverity.critical:
        return Colors.red.shade900;
    }
  }

  IconData _getIcon(ConflictSeverity severity) {
    switch (severity) {
      case ConflictSeverity.warning:
        return Icons.warning_amber_rounded;
      case ConflictSeverity.error:
        return Icons.error_outline_rounded;
      case ConflictSeverity.critical:
        return Icons.dangerous_rounded;
    }
  }
}

/// Animated pulse effect for attention
class _AnimatedPulse extends StatefulWidget {
  final Widget child;

  const _AnimatedPulse({required this.child});

  @override
  State<_AnimatedPulse> createState() => _AnimatedPulseState();
}

class _AnimatedPulseState extends State<_AnimatedPulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.7).animate(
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
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Conflict highlight overlay for timetable items
class TimetableConflictHighlight extends StatelessWidget {
  final Widget child;
  final List<TimetableConflictData> conflicts;
  final bool showBorder;
  final bool showBadge;

  const TimetableConflictHighlight({
    super.key,
    required this.child,
    required this.conflicts,
    this.showBorder = true,
    this.showBadge = true,
  });

  bool get hasConflicts => conflicts.isNotEmpty;

  ConflictSeverity get highestSeverity {
    if (conflicts.isEmpty) return ConflictSeverity.warning;

    var highest = ConflictSeverity.warning;
    for (final conflict in conflicts) {
      if (conflict.severity == ConflictSeverity.critical) {
        return ConflictSeverity.critical;
      }
      if (conflict.severity == ConflictSeverity.error) {
        highest = ConflictSeverity.error;
      }
    }
    return highest;
  }

  @override
  Widget build(BuildContext context) {
    if (!hasConflicts) return child;

    return Stack(
      children: [
        // Highlighted container with border
        if (showBorder)
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: _getColor(highestSeverity),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: child,
          )
        else
          child,

        // Conflict badge in top-right corner
        if (showBadge)
          Positioned(
            top: 4,
            right: 4,
            child: ConflictIndicatorBadge(
              severity: highestSeverity,
              conflictCount: conflicts.length,
              onTap: () => _showConflictDetails(context),
            ),
          ),
      ],
    );
  }

  Color _getColor(ConflictSeverity severity) {
    switch (severity) {
      case ConflictSeverity.warning:
        return Colors.orange;
      case ConflictSeverity.error:
        return Colors.red.shade600;
      case ConflictSeverity.critical:
        return Colors.red.shade900;
    }
  }

  void _showConflictDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ConflictDetailsSheet(conflicts: conflicts),
    );
  }
}

/// Bottom sheet showing conflict details
class ConflictDetailsSheet extends StatelessWidget {
  final List<TimetableConflictData> conflicts;

  const ConflictDetailsSheet({
    super.key,
    required this.conflicts,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.red.shade600,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Scheduling Conflicts (${conflicts.length})',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Conflict list
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: conflicts.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final conflict = conflicts[index];
                return _buildConflictItem(context, conflict, index + 1);
              },
            ),
          ),

          const SizedBox(height: 20),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Dismiss'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    // ✅ IMPLEMENTED: Navigate to conflict resolution screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ConflictResolutionScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('Resolve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConflictItem(
    BuildContext context,
    TimetableConflictData conflict,
    int number,
  ) {
    final theme = Theme.of(context);
    final severityColor = _getSeverityColor(conflict.severity);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: severityColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: severityColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Conflict number and severity
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: severityColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _getSeverityLabel(conflict.severity),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: severityColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Description
          Text(
            conflict.description,
            style: theme.textTheme.bodyMedium,
          ),

          // Resolution suggestion
          if (conflict.resolutionSuggestion != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    size: 16,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      conflict.resolutionSuggestion!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Time info
          if (conflict.conflictTime != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: theme.hintColor),
                const SizedBox(width: 4),
                Text(
                  _formatTime(conflict.conflictTime!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _getSeverityColor(ConflictSeverity severity) {
    switch (severity) {
      case ConflictSeverity.warning:
        return Colors.orange;
      case ConflictSeverity.error:
        return Colors.red.shade600;
      case ConflictSeverity.critical:
        return Colors.red.shade900;
    }
  }

  String _getSeverityLabel(ConflictSeverity severity) {
    switch (severity) {
      case ConflictSeverity.warning:
        return 'Warning';
      case ConflictSeverity.error:
        return 'Error';
      case ConflictSeverity.critical:
        return 'Critical';
    }
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

/// Inline compact conflict warning
class ConflictWarningChip extends StatelessWidget {
  final int conflictCount;
  final VoidCallback? onTap;

  const ConflictWarningChip({
    super.key,
    required this.conflictCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber, size: 14, color: Colors.red.shade700),
            const SizedBox(width: 4),
            Text(
              '$conflictCount conflict${conflictCount > 1 ? 's' : ''}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.red.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
