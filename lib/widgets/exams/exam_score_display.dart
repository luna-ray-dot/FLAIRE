import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam score display widget
class ExamScoreDisplay extends StatelessWidget {

  const ExamScoreDisplay({
    super.key,
    required this.score,
    required this.totalScore,
    required this.percentage,
    required this.grade,
  });
  final int score;
  final int totalScore;
  final double percentage;
  final String grade;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingXL),
      decoration: BoxDecoration(
        gradient: _getScoreGradient(percentage),
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        boxShadow: [
          BoxShadow(
            color: _getScoreColor(percentage).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Score Circle
          _buildScoreCircle(),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Grade and Percentage
          _buildGradeDisplay(),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Score Details
          _buildScoreDetails(),
        ],
      ),
    );
  }

  Widget _buildScoreCircle() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Background Circle
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
        
        // Progress Circle
        SizedBox(
          width: 120,
          height: 120,
          child: CircularProgressIndicator(
            value: percentage / 100,
            strokeWidth: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.3),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        
        // Score Text
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              score.toString(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              '/ $totalScore',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGradeDisplay() {
    return Column(
      children: [
        Text(
          grade,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          '${percentage.toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 18,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreDetails() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingL,
        vertical: AppTheme.spacingM,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildScoreDetail('Correct', score, Icons.check_circle),
          _buildScoreDetail('Total', totalScore, Icons.quiz),
          _buildScoreDetail('Accuracy', percentage, Icons.emoji_events),
        ],
      ),
    );
  }

  Widget _buildScoreDetail(String label, dynamic value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 20,
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          value is double ? '${value.toStringAsFixed(1)}%' : value.toString(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  LinearGradient _getScoreGradient(double percentage) {
    if (percentage >= 90) {
      return const LinearGradient(
        colors: [AppTheme.successColor, Color(0xFF4CAF50)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (percentage >= 80) {
      return const LinearGradient(
        colors: [AppTheme.primaryColor, Color(0xFF2196F3)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (percentage >= 70) {
      return const LinearGradient(
        colors: [AppTheme.warningColor, Color(0xFFFF9800)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else {
      return const LinearGradient(
        colors: [AppTheme.errorColor, Color(0xFFF44336)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
  }

  Color _getScoreColor(double percentage) {
    if (percentage >= 90) {
      return AppTheme.successColor;
    } else if (percentage >= 80) {
      return AppTheme.primaryColor;
    } else if (percentage >= 70) {
      return AppTheme.warningColor;
    } else {
      return AppTheme.errorColor;
    }
  }
}