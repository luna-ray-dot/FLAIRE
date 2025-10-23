import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';

/// Simplified AI Study Plan Card for Dashboard
/// Shows personalized study recommendations based on user data
class AIStudyPlanCard extends StatelessWidget {
  const AIStudyPlanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;

    if (userId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildLoadingCard();
        }

        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final subjects =
            (userData?['subjects'] as List<dynamic>?)?.cast<String>() ?? [];
        final level = userData?['level'] ?? 1;
        final xp = userData?['xp'] ?? 0;

        final recommendations = _generateRecommendations(subjects, level, xp);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor.withValues(alpha: 0.1),
                AppTheme.secondaryColor.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusXXL),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusXXL),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.87),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: AppTheme.headerGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingM),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppTheme.gradientText(
                                'Today\'s Study Plan',
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Personalized for Level $level',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.refresh,
                            color: AppTheme.primaryColor,
                          ),
                          onPressed: () {
                            // Trigger refresh by rebuilding
                            (context as Element).markNeedsBuild();
                          },
                          tooltip: 'Refresh plan',
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Recommendations
                    ...recommendations
                        .map((item) => _buildPlanItem(context, item)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
      padding: const EdgeInsets.all(AppTheme.spacingXL),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.1),
            AppTheme.secondaryColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXXL),
      ),
      child: Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      ),
    );
  }

  Widget _buildPlanItem(BuildContext context, StudyPlanItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getPriorityColor(item.priority).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority indicator
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _getPriorityColor(item.priority).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getPriorityIcon(item.priority),
              size: 16,
              color: _getPriorityColor(item.priority),
            ),
          ),

          const SizedBox(width: AppTheme.spacingM),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.topic,
                        style: ResponsiveTypography.body2(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 12,
                            color: AppTheme.primaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${item.estimatedMinutes}m',
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (item.subject.isNotEmpty)
                  Text(
                    item.subject,
                    style: ResponsiveTypography.caption1(context).copyWith(
                      color: AppTheme.secondaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: ResponsiveTypography.caption2(context).copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<StudyPlanItem> _generateRecommendations(
      List<String> subjects, int level, int xp) {
    final recommendations = <StudyPlanItem>[];

    // Morning review (always include)
    recommendations.add(
      StudyPlanItem(
        topic: 'Morning Review Session',
        subject: subjects.isNotEmpty ? subjects.first : 'General',
        estimatedMinutes: 15,
        priority: 'High',
        description: 'Review flashcards from yesterday to reinforce learning',
      ),
    );

    // Practice quiz based on level
    if (level >= 5) {
      recommendations.add(
        StudyPlanItem(
          topic: 'Advanced Practice Quiz',
          subject: subjects.length > 1
              ? subjects[1]
              : (subjects.isNotEmpty ? subjects.first : 'General'),
          estimatedMinutes: 25,
          priority: 'High',
          description: 'Challenge yourself with harder questions',
        ),
      );
    } else {
      recommendations.add(
        StudyPlanItem(
          topic: 'Practice Quiz',
          subject: subjects.isNotEmpty ? subjects.first : 'General',
          estimatedMinutes: 20,
          priority: 'Medium',
          description: 'Test your knowledge with a quick quiz',
        ),
      );
    }

    // Battle recommendation
    recommendations.add(
      StudyPlanItem(
        topic: 'Join a Knowledge Battle',
        subject: subjects.isNotEmpty ? subjects.first : 'General',
        estimatedMinutes: 15,
        priority: 'Medium',
        description: 'Compete with others to earn XP and improve ranking',
      ),
    );

    // Study new material
    if (subjects.isNotEmpty) {
      recommendations.add(
        StudyPlanItem(
          topic: 'Study New Material',
          subject: subjects.last,
          estimatedMinutes: 30,
          priority: level < 10 ? 'High' : 'Medium',
          description: 'Learn new concepts and expand your knowledge',
        ),
      );
    }

    // Group study (for higher levels)
    if (level >= 10) {
      recommendations.add(
        StudyPlanItem(
          topic: 'Group Study Session',
          subject: 'Collaborative',
          estimatedMinutes: 40,
          priority: 'Low',
          description: 'Connect with study groups for peer learning',
        ),
      );
    }

    // Evening review
    recommendations.add(
      StudyPlanItem(
        topic: 'Evening Recap',
        subject: 'All Subjects',
        estimatedMinutes: 10,
        priority: 'Low',
        description: 'Quick review of today\'s learning before rest',
      ),
    );

    return recommendations.take(5).toList();
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red.shade400;
      case 'medium':
        return Colors.orange.shade400;
      case 'low':
        return Colors.green.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  IconData _getPriorityIcon(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Icons.priority_high;
      case 'medium':
        return Icons.horizontal_rule;
      case 'low':
        return Icons.arrow_downward;
      default:
        return Icons.remove;
    }
  }
}

/// Model for a single study plan item
class StudyPlanItem {
  final String topic;
  final String subject;
  final int estimatedMinutes;
  final String priority;
  final String description;

  StudyPlanItem({
    required this.topic,
    required this.subject,
    required this.estimatedMinutes,
    required this.priority,
    required this.description,
  });
}
