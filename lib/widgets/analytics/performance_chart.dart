import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Performance chart widget
class PerformanceChart extends StatelessWidget {

  const PerformanceChart({
    super.key,
    required this.performanceData,
  });
  final List<dynamic> performanceData;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.trending_up,
                  color: AppTheme.successColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Performance Trends',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Track your performance over time across different subjects.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Chart Placeholder
          Container(
            height: 250,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.borderColor,
              ),
            ),
            child: _buildChart(),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Performance Summary
          _buildPerformanceSummary(),
        ],
      ),
    );
  }

  Widget _buildChart() {
    if (performanceData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.show_chart,
              size: 48,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'No Performance Data',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Take exams and study sessions to see your performance trends',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Simple line chart representation
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Column(
        children: [
          // Chart Title
          Text(
            'Performance Over Time',
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          
          // Chart Area
          Expanded(
            child: CustomPaint(
              painter: PerformanceChartPainter(performanceData),
              size: Size.infinite,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Legend
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    final subjects = performanceData.map((data) => data['subject'] as String? ?? 'Unknown').toSet().toList();
    
    return Wrap(
      spacing: AppTheme.spacingM,
      runSpacing: AppTheme.spacingS,
      children: subjects.map((subject) {
        final color = _getSubjectColor(subject);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppTheme.spacingS),
            Text(
              subject,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildPerformanceSummary() {
    if (performanceData.isEmpty) {
      return const SizedBox.shrink();
    }

    final latestScores = performanceData.take(5).map((data) => data['score'] as double? ?? 0.0).toList();
    final averageScore = latestScores.isNotEmpty ? latestScores.reduce((a, b) => a + b) / latestScores.length : 0.0;
    final improvement = latestScores.length > 1 ? latestScores.last - latestScores.first : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          Text(
            'Performance Summary',
            style: AppTheme.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem('Average', '${(averageScore * 100).toStringAsFixed(0)}%', AppTheme.primaryColor),
              _buildSummaryItem('Improvement', '${improvement > 0 ? '+' : ''}${(improvement * 100).toStringAsFixed(0)}%', 
                  improvement > 0 ? AppTheme.successColor : AppTheme.errorColor),
              _buildSummaryItem('Sessions', performanceData.length.toString(), AppTheme.secondaryColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.bodyLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Color _getSubjectColor(String subject) {
    final colors = [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
      AppTheme.successColor,
      AppTheme.warningColor,
      AppTheme.errorColor,
    ];
    final index = subject.hashCode % colors.length;
    return colors[index];
  }
}

/// Custom painter for performance chart
class PerformanceChartPainter extends CustomPainter {

  const PerformanceChartPainter(this.data);
  final List<dynamic> data;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final subjects = data.map((d) => d['subject'] as String? ?? 'Unknown').toSet().toList();
    
    for (int i = 0; i < subjects.length; i++) {
      final subject = subjects[i];
      final subjectData = data.where((d) => d['subject'] == subject).toList();
      
      if (subjectData.isEmpty) continue;
      
      paint.color = _getSubjectColor(subject);
      
      final path = Path();
      const maxScore = 1.0;
      const minScore = 0.0;
      
      for (int j = 0; j < subjectData.length; j++) {
        final score = subjectData[j]['score'] as double? ?? 0.0;
        final x = (j / (subjectData.length - 1)) * size.width;
        final y = size.height - ((score - minScore) / (maxScore - minScore)) * size.height;
        
        if (j == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      
      canvas.drawPath(path, paint);
      
      // Draw points
      paint.style = PaintingStyle.fill;
      for (int j = 0; j < subjectData.length; j++) {
        final score = subjectData[j]['score'] as double? ?? 0.0;
        final x = (j / (subjectData.length - 1)) * size.width;
        final y = size.height - ((score - minScore) / (maxScore - minScore)) * size.height;
        
        canvas.drawCircle(Offset(x, y), 4, paint);
      }
      paint.style = PaintingStyle.stroke;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

  Color _getSubjectColor(String subject) {
    final colors = [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
      AppTheme.successColor,
      AppTheme.warningColor,
      AppTheme.errorColor,
    ];
    final index = subject.hashCode % colors.length;
    return colors[index];
  }
}
