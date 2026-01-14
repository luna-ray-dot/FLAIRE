import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../animated_progress_indicator.dart';

/// Subtle indicator showing a timetable slot was adapted
/// Shows a small icon with tooltip explaining why
class AdaptationIndicator extends StatelessWidget {
  const AdaptationIndicator({
    super.key,
    this.reason,
    this.adaptedAt,
  });

  final String? reason;
  final DateTime? adaptedAt;

  @override
  Widget build(BuildContext context) {
    if (reason == null) return const SizedBox.shrink();

    return Tooltip(
      message: reason!,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppTheme.accentColor.withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.auto_fix_high,
          size: 14,
          color: AppTheme.accentColor,
        ),
      ),
    );
  }
}

/// Minimal badge showing adaptation status
class AdaptationBadge extends StatelessWidget {
  const AdaptationBadge({
    super.key,
    required this.isAdapted,
    this.reason,
  });

  final bool isAdapted;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    if (!isAdapted) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.accentColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(
            Icons.auto_fix_high,
            size: 10,
            color: AppTheme.accentColor,
          ),
          SizedBox(width: 4),
          Text(
            'Adapted',
            style: TextStyle(
              fontSize: 9,
              color: AppTheme.accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// GAP #2 FIX: Accept/Reject UI for Adaptations
// ============================================================

/// Card showing an adapted event with Accept/Reject buttons
///
/// Displays when AI has suggested a schedule change that needs user confirmation
class AdaptationConfirmationCard extends StatelessWidget {
  const AdaptationConfirmationCard({
    super.key,
    required this.event,
    required this.onAccept,
    required this.onReject,
  });

  final Map<String, dynamic> event;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final title = event['title'] ?? event['topicTitle'] ?? 'Study Session';
    final reason = event['adaptationReason'] ?? 'AI optimized your schedule';
    final action = event['adaptationAction'] ?? 'modified';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accentColor.withValues(alpha: 0.1),
            AppTheme.primaryColor.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.accentColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.1),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_fix_high,
                    size: 20,
                    color: AppTheme.accentColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Schedule Suggestion',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.accentColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Action type badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getActionColor(action).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    action == 'reduce'
                        ? '⬇️ Time Reduced'
                        : action == 'expand'
                            ? '⬆️ Extra Review Added'
                            : '🔄 Schedule Modified',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _getActionColor(action),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Reason
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: Colors.amber.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reason,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.8),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Accept/Reject buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onReject,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Revert'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade400,
                          side: BorderSide(color: Colors.red.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onAccept,
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Accept'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'reduce':
        return Colors.green;
      case 'expand':
        return Colors.orange;
      default:
        return AppTheme.accentColor;
    }
  }
}

// ============================================================
// GAP #3 FIX: Adaptation Recommendations Panel
// ============================================================

/// Panel showing adaptation patterns and recommendations
class AdaptationRecommendationsPanel extends StatelessWidget {
  const AdaptationRecommendationsPanel({
    super.key,
    required this.recommendations,
    this.onDismiss,
  });

  final Map<String, dynamic> recommendations;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final patterns = recommendations['patterns'] as Map<String, dynamic>? ?? {};
    final optimalSlots = patterns['optimalTimeSlots'] as List<dynamic>? ?? [];
    final problematicSlots =
        patterns['problematicTimeSlots'] as List<dynamic>? ?? [];
    final subjectPerformance =
        patterns['subjectPerformance'] as Map<String, dynamic>? ?? {};
    final totalCompletions = recommendations['totalCompletions'] ?? 0;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: const [
                  AppTheme.primaryColor,
                  AppTheme.accentColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.insights,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Learning Patterns',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'AI-analyzed insights from your study sessions',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    onPressed: onDismiss,
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
              ],
            ),
          ),

          // Stats overview
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Completion stat
                _buildStatRow(
                  icon: Icons.check_circle_outline,
                  label: 'Sessions Analyzed',
                  value: '$totalCompletions',
                  color: Colors.green,
                ),
                const SizedBox(height: 16),

                // Optimal times
                if (optimalSlots.isNotEmpty) ...[
                  const Text(
                    '🌟 Best Study Times',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: optimalSlots
                        .map((hour) => _buildTimeChip(
                              hour: hour as int,
                              isOptimal: true,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // Problematic times
                if (problematicSlots.isNotEmpty) ...[
                  const Text(
                    '⚠️ Consider Avoiding',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: problematicSlots
                        .map((hour) => _buildTimeChip(
                              hour: hour as int,
                              isOptimal: false,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // Subject performance
                if (subjectPerformance.isNotEmpty) ...[
                  const Text(
                    '📚 Subject Performance',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...subjectPerformance.entries.map(
                    (entry) => _buildSubjectProgressBar(
                      subject: entry.key,
                      score: (entry.value as num).toDouble(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(fontSize: 14),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeChip({required int hour, required bool isOptimal}) {
    final timeStr = hour == 0
        ? '12 AM'
        : hour < 12
            ? '$hour AM'
            : hour == 12
                ? '12 PM'
                : '${hour - 12} PM';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOptimal
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOptimal
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.orange.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        timeStr,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isOptimal ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  Widget _buildSubjectProgressBar({
    required String subject,
    required double score,
  }) {
    final percentage = (score * 100).clamp(0, 100);
    final color = percentage >= 80
        ? Colors.green
        : percentage >= 60
            ? Colors.orange
            : Colors.red;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                subject,
                style: const TextStyle(fontSize: 13),
              ),
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedProgressIndicator(
            value: score,
            height: 6,
            color: color,
            backgroundColor: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}
