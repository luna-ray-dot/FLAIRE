import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam timer widget
class ExamTimerWidget extends StatelessWidget {

  const ExamTimerWidget({
    super.key,
    required this.timeRemaining,
    required this.onTimeUp,
  });
  final int timeRemaining;
  final VoidCallback onTimeUp;

  @override
  Widget build(BuildContext context) {
    final hours = timeRemaining ~/ 3600;
    final minutes = (timeRemaining % 3600) ~/ 60;
    final seconds = timeRemaining % 60;
    
    final isWarning = timeRemaining <= 300; // 5 minutes
    final isCritical = timeRemaining <= 60; // 1 minute
    
    Color timerColor;
    if (isCritical) {
      timerColor = AppTheme.errorColor;
    } else if (isWarning) {
      timerColor = AppTheme.warningColor;
    } else {
      timerColor = AppTheme.primaryColor;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingM,
        vertical: AppTheme.spacingS,
      ),
      decoration: BoxDecoration(
        color: timerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: timerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer,
            color: timerColor,
            size: 18,
          ),
          const SizedBox(width: AppTheme.spacingS),
          Text(
            _formatTime(hours, minutes, seconds),
            style: TextStyle(
              color: timerColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int hours, int minutes, int seconds) {
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }
}