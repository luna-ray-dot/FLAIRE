import 'package:flutter/material.dart';
import '../../models/dashboard_widget_data.dart';
import '../animated_progress_indicator.dart';

/// 🆕 Mastery Visualization Widget
/// Displays real-time mastery with circular progress, trends, and subject breakdown
class MasteryVisualizationWidget extends StatelessWidget {
  final MasteryWidgetData data;
  final VoidCallback? onTap;

  const MasteryVisualizationWidget({
    super.key,
    required this.data,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Icon(Icons.school,
                      color: Theme.of(context).primaryColor, size: 28),
                  const SizedBox(width: 12),
                  const Text(
                    'Overall Mastery',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: data
                          .getMasteryColor(data.overallMastery)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      data.getMasteryLevel(data.overallMastery),
                      style: TextStyle(
                        color: data.getMasteryColor(data.overallMastery),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Overall Mastery Circle
              Row(
                children: [
                  // Circular progress
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: CircularProgressIndicator(
                            value: data.overallMastery,
                            strokeWidth: 12,
                            backgroundColor: Colors.grey[200],
                            valueColor: AlwaysStoppedAnimation<Color>(
                              data.getMasteryColor(data.overallMastery),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${(data.overallMastery * 100).toInt()}%',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color:
                                    data.getMasteryColor(data.overallMastery),
                              ),
                            ),
                            const Text(
                              'Mastery',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),

                  // Trends
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (data.improvingSubjects.isNotEmpty) ...[
                          const Row(
                            children: [
                              Icon(Icons.trending_up,
                                  color: Colors.green, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Improving',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: data.improvingSubjects
                                .map((subject) =>
                                    _buildSubjectChip(subject, Colors.green))
                                .toList(),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (data.decliningSubjects.isNotEmpty) ...[
                          const Row(
                            children: [
                              Icon(Icons.trending_down,
                                  color: Colors.red, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Needs Attention',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: data.decliningSubjects
                                .map((subject) =>
                                    _buildSubjectChip(subject, Colors.red))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Subject breakdown
              const Text(
                'Subject Mastery',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...data.subjectMastery.entries
                  .map((entry) => _buildSubjectMasteryBar(
                        context,
                        entry.key,
                        entry.value,
                      )),
              const SizedBox(height: 8),

              // Last updated
              Text(
                'Updated ${_formatTime(data.lastUpdated)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectChip(String subject, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        subject,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildSubjectMasteryBar(
      BuildContext context, String subject, double mastery) {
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
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              Text(
                '${(mastery * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: data.getMasteryColor(mastery),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedProgressIndicator(
            value: mastery,
            height: 8,
            color: data.getMasteryColor(mastery),
            backgroundColor: Colors.grey[200],
            borderRadius: BorderRadius.circular(4),
            animationDuration: const Duration(milliseconds: 800),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}
