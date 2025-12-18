// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../models/achievement.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/achievement_share_sheet.dart';

class AchievementDetailScreen extends StatefulWidget {
  const AchievementDetailScreen({
    super.key,
    required this.achievement,
  });
  final Achievement achievement;

  @override
  State<AchievementDetailScreen> createState() =>
      _AchievementDetailScreenState();
}

class _AchievementDetailScreenState extends State<AchievementDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  late AnimationController _progressController;
  late Animation<double> _celebrationAnimation;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _celebrationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));

    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: widget.achievement.currentValue / widget.achievement.targetValue,
    ).animate(CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOut,
    ));

    if (widget.achievement.isEarned) {
      _celebrationController.forward();
    }
    _progressController.forward();
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Achievement Details',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (widget.achievement.isEarned)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareAchievement,
              tooltip: 'Share Achievement',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Subtle frosted guidance banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Tap badges to view tips and rewards. Share earned achievements!',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Achievement Header
            AnimatedListCard(
              index: 0,
              child: _buildAchievementHeader(),
            ),

            const SizedBox(height: 16),

            // Achievement Details
            AnimatedListCard(
              index: 1,
              child: _buildAchievementDetails(),
            ),

            const SizedBox(height: 16),

            // Progress Section
            AnimatedListCard(
              index: 2,
              child: _buildProgressSection(),
            ),

            const SizedBox(height: 16),

            // Rewards Section
            AnimatedListCard(
              index: 3,
              child: _buildRewardsSection(),
            ),

            const SizedBox(height: 16),

            // Tips Section
            AnimatedListCard(
              index: 4,
              child: _buildTipsSection(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.achievement.isEarned
              ? [Colors.grey.shade400, Colors.grey.shade600]
              : [Colors.grey.shade300, Colors.grey.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Achievement Icon
          AnimatedBuilder(
            animation: _celebrationAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: widget.achievement.isEarned
                    ? _celebrationAnimation.value
                    : 1.0,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(
                    _getAchievementIcon(widget.achievement.icon),
                    size: 60,
                    color: widget.achievement.isEarned
                        ? Colors.grey.shade600
                        : Colors.grey.shade400,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Achievement Title
          Text(
            widget.achievement.title,
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          // Achievement Description
          Text(
            widget.achievement.description,
            style: glassTextStyle(
              ResponsiveTypography.body1(context),
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: widget.achievement.isEarned ? Colors.green : Colors.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.achievement.isEarned
                      ? Icons.check_circle
                      : Icons.timer,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.achievement.isEarned ? 'Earned' : 'In Progress',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Achievement Details',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(
                'Category', widget.achievement.category.toUpperCase()),
            _buildDetailRow('XP Reward', '${widget.achievement.xpReward} XP'),
            _buildDetailRow('Target',
                '${widget.achievement.targetValue} ${widget.achievement.unit}'),
            _buildDetailRow('Current Progress',
                '${widget.achievement.currentValue} ${widget.achievement.unit}'),
            if (widget.achievement.isEarned &&
                widget.achievement.earnedAt != null)
              _buildDetailRow(
                  'Earned On', _formatDate(widget.achievement.earnedAt!)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection() {
    final progress =
        widget.achievement.currentValue / widget.achievement.targetValue;
    final percentage = (progress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Progress Bar
            AnimatedBuilder(
              animation: _progressAnimation,
              builder: (context, child) {
                return Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            '${widget.achievement.currentValue} / ${widget.achievement.targetValue}'),
                        Text('$percentage%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _progressAnimation.value,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.achievement.isEarned
                            ? Colors.green
                            : Colors.blue,
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            // Progress Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildProgressStat(
                  'Remaining',
                  '${widget.achievement.targetValue - widget.achievement.currentValue}',
                  Icons.flag,
                  Colors.orange,
                ),
                _buildProgressStat(
                  'Progress',
                  '$percentage%',
                  Icons.trending_up,
                  Colors.blue,
                ),
                _buildProgressStat(
                  'XP',
                  '${widget.achievement.xpReward}',
                  Icons.star,
                  Colors.amber,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rewards',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildRewardItem(
              'Experience Points',
              '${widget.achievement.xpReward} XP',
              Icons.star,
              Colors.amber,
              widget.achievement.isEarned,
            ),
            _buildRewardItem(
              'Achievement Badge',
              'Unlock this badge',
              Icons.workspace_premium,
              Colors.purple,
              widget.achievement.isEarned,
            ),
            _buildRewardItem(
              'Profile Showcase',
              'Display on your profile',
              Icons.person,
              Colors.blue,
              widget.achievement.isEarned,
            ),
            if (widget.achievement.category == 'milestone')
              _buildRewardItem(
                'Special Title',
                'Unlock special title',
                Icons.military_tech,
                Colors.red,
                widget.achievement.isEarned,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tips to Earn This Achievement',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._getAchievementTips(widget.achievement).map((tip) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb,
                      color: Colors.grey.shade300,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tip,
                        style: glassTextStyle(
                          ResponsiveTypography.body2(context),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStat(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
        ),
      ],
    );
  }

  Widget _buildRewardItem(String title, String description, IconData icon,
      Color color, bool isEarned) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isEarned ? color.withValues(alpha: 0.1) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEarned ? color : Colors.grey.shade300,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isEarned ? color : Colors.grey.shade400,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isEarned ? color : Colors.grey.shade600,
                  ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isEarned ? color : Colors.grey.shade500,
                      ),
                ),
              ],
            ),
          ),
          if (isEarned)
            Icon(
              Icons.check_circle,
              color: color,
              size: 20,
            ),
        ],
      ),
    );
  }

  IconData _getAchievementIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'study_streak':
        return Icons.local_fire_department;
      case 'flashcard_master':
        return Icons.quiz;
      case 'battle_champion':
        return Icons.sports_esports;
      case 'exam_expert':
        return Icons.school;
      case 'time_master':
        return Icons.timer;
      case 'subject_expert':
        return Icons.subject;
      case 'social_learner':
        return Icons.people;
      case 'ai_tutor_fan':
        return Icons.smart_toy;
      case 'document_processor':
        return Icons.description;
      case 'milestone':
        return Icons.flag;
      default:
        return Icons.workspace_premium;
    }
  }

  List<String> _getAchievementTips(Achievement achievement) {
    switch (achievement.category.toLowerCase()) {
      case 'study':
        return [
          'Study consistently every day to build your streak',
          'Set daily study goals and track your progress',
          'Use the study timer to maintain focus during sessions',
          'Review your flashcards regularly to reinforce learning',
        ];
      case 'battle':
        return [
          'Participate in battles regularly to improve your skills',
          'Practice with different subjects to become well-rounded',
          'Study before battles to increase your chances of winning',
          'Join group battles to learn from other students',
        ];
      case 'social':
        return [
          'Join study groups and participate in discussions',
          'Share your knowledge by helping other students',
          'Create and share flashcards with the community',
          'Engage with the AI tutor to improve your learning',
        ];
      case 'milestone':
        return [
          'Set long-term learning goals and work towards them',
          'Track your progress regularly and celebrate small wins',
          'Stay consistent with your study routine',
          'Use all available features to maximize your learning',
        ];
      default:
        return [
          'Keep using the app regularly to unlock this achievement',
          'Explore different features to discover new learning opportunities',
          'Set personal goals and work towards achieving them',
        ];
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _shareAchievement() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AchievementShareSheet(
        achievement: widget.achievement,
      ),
    );
  }
}
