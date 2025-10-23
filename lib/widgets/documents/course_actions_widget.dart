import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Course actions widget
class CourseActionsWidget extends StatelessWidget {

  const CourseActionsWidget({
    super.key,
    required this.course,
    required this.onStartStudy,
    required this.onTakeExam,
    required this.onViewAnalytics,
  });
  final dynamic course;
  final VoidCallback onStartStudy;
  final VoidCallback onTakeExam;
  final VoidCallback onViewAnalytics;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: AppTheme.headline6,
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Action Buttons
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'Start Study',
                  Icons.school,
                  AppTheme.primaryColor,
                  onStartStudy,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildActionButton(
                  'Take Exam',
                  Icons.quiz,
                  AppTheme.secondaryColor,
                  onTakeExam,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'View Analytics',
                  Icons.analytics,
                  AppTheme.successColor,
                  onViewAnalytics,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildActionButton(
                  'Share Course',
                  Icons.share,
                  AppTheme.warningColor,
                  () => _shareCourse(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _shareCourse(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sharing course: ${course.title}'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }
}
