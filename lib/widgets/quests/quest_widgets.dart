import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../services/daily_quest_service.dart';

/// Daily quest UI widgets
///
/// Features:
/// - Quest cards
/// - Progress indicators
/// - Quest list
/// - Completion animations
/// - Reward display

/// Quest list widget
class QuestListWidget extends StatelessWidget {
  const QuestListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final questService = Provider.of<DailyQuestService>(context);
    final quests = questService.activeQuests;
    final stats = questService.getStatistics();

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Quests',
                style: DesignTokens.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: DesignTokens.space3,
                  vertical: DesignTokens.space2,
                ),
                decoration: BoxDecoration(
                  color: DesignTokens.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
                ),
                child: Text(
                  '${stats['completedToday']}/${quests.length} Complete',
                  style: DesignTokens.bodyMedium.copyWith(
                    color: DesignTokens.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space4),
          if (quests.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.all(DesignTokens.space6),
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 64,
                      color: DesignTokens.success,
                    ),
                    SizedBox(height: DesignTokens.space3),
                    Text(
                      'All Quests Complete!',
                      style: DesignTokens.titleLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: DesignTokens.space2),
                    Text(
                      'Check back tomorrow for new challenges',
                      style: DesignTokens.bodyMedium.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...quests.map((quest) => Padding(
                  padding: EdgeInsets.only(bottom: DesignTokens.space3),
                  child: QuestCard(quest: quest),
                )),
        ],
      ),
    );
  }
}

/// Quest card widget
class QuestCard extends StatelessWidget {
  final Quest quest;

  const QuestCard({
    super.key,
    required this.quest,
  });

  @override
  Widget build(BuildContext context) {
    final difficultyColor = _getDifficultyColor(quest.difficulty);
    final categoryIcon = _getCategoryIcon(quest.category);
    final timeLeft = quest.expiresAt.difference(DateTime.now());

    return Container(
      decoration: BoxDecoration(
        color: quest.completed
            ? DesignTokens.success.withValues(alpha: 0.1)
            : DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        border: Border.all(
          color: quest.completed
              ? DesignTokens.success
              : difficultyColor.withValues(alpha: 0.3),
          width: quest.completed ? 2 : 1,
        ),
        boxShadow: quest.completed ? [] : DesignTokens.elevationMD,
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(DesignTokens.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(DesignTokens.space2),
                      decoration: BoxDecoration(
                        color: difficultyColor.withValues(alpha: 0.2),
                        borderRadius:
                            BorderRadius.circular(DesignTokens.radiusSM),
                      ),
                      child: Icon(
                        categoryIcon,
                        color: difficultyColor,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: DesignTokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quest.title,
                            style: DesignTokens.bodyLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: DesignTokens.space1),
                          Text(
                            quest.description,
                            style: DesignTokens.bodySmall.copyWith(
                              color: DesignTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: DesignTokens.space2,
                        vertical: DesignTokens.space1,
                      ),
                      decoration: BoxDecoration(
                        color: difficultyColor,
                        borderRadius:
                            BorderRadius.circular(DesignTokens.radiusFull),
                      ),
                      child: Text(
                        '+${quest.xpReward} XP',
                        style: DesignTokens.labelSmall.copyWith(
                          color: DesignTokens.neutral0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: DesignTokens.space3),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${quest.currentProgress} / ${quest.targetValue}',
                                style: DesignTokens.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${(quest.progress * 100).toInt()}%',
                                style: DesignTokens.bodySmall.copyWith(
                                  color: DesignTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: DesignTokens.space2),
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(DesignTokens.radiusFull),
                            child: LinearProgressIndicator(
                              value: quest.progress,
                              backgroundColor: DesignTokens.neutral200,
                              valueColor:
                                  AlwaysStoppedAnimation(difficultyColor),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!quest.completed) ...[
                  SizedBox(height: DesignTokens.space3),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: timeLeft.inHours < 2
                            ? DesignTokens.error
                            : DesignTokens.textTertiary,
                      ),
                      SizedBox(width: DesignTokens.space1),
                      Text(
                        _formatTimeLeft(timeLeft),
                        style: DesignTokens.labelSmall.copyWith(
                          color: timeLeft.inHours < 2
                              ? DesignTokens.error
                              : DesignTokens.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (quest.completed)
            Positioned(
              top: DesignTokens.space2,
              right: DesignTokens.space2,
              child: Container(
                padding: EdgeInsets.all(DesignTokens.space2),
                decoration: const BoxDecoration(
                  color: DesignTokens.success,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  color: DesignTokens.neutral0,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(QuestDifficulty difficulty) {
    switch (difficulty) {
      case QuestDifficulty.easy:
        return DesignTokens.success;
      case QuestDifficulty.medium:
        return DesignTokens.info;
      case QuestDifficulty.hard:
        return DesignTokens.warning;
      case QuestDifficulty.epic:
        return DesignTokens.error;
    }
  }

  IconData _getCategoryIcon(QuestCategory category) {
    switch (category) {
      case QuestCategory.study:
        return Icons.menu_book;
      case QuestCategory.streak:
        return Icons.local_fire_department;
      case QuestCategory.mastery:
        return Icons.emoji_events;
      case QuestCategory.social:
        return Icons.people;
      case QuestCategory.speed:
        return Icons.flash_on;
    }
  }

  String _formatTimeLeft(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m left';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m left';
    } else {
      return 'Expiring soon';
    }
  }
}

/// Quest statistics widget
class QuestStatisticsWidget extends StatelessWidget {
  const QuestStatisticsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final questService = Provider.of<DailyQuestService>(context);
    final stats = questService.getStatistics();

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quest Statistics',
            style: DesignTokens.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: DesignTokens.space4),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.check_circle,
                  label: 'Completed',
                  value: '${stats['totalCompleted']}',
                  color: DesignTokens.success,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _StatCard(
                  icon: Icons.stars,
                  label: 'XP Earned',
                  value: '${stats['totalXPEarned']}',
                  color: DesignTokens.warning,
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space3),
          Container(
            padding: EdgeInsets.all(DesignTokens.space3),
            decoration: BoxDecoration(
              color: DesignTokens.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.trending_up,
                  color: DesignTokens.primary,
                  size: 20,
                ),
                SizedBox(width: DesignTokens.space2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Completion Rate',
                        style: DesignTokens.bodySmall.copyWith(
                          color: DesignTokens.textSecondary,
                        ),
                      ),
                      SizedBox(height: DesignTokens.space1),
                      Text(
                        '${((stats['completionRate'] as double) * 100).toInt()}%',
                        style: DesignTokens.titleLarge.copyWith(
                          fontWeight: FontWeight.w700,
                          color: DesignTokens.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({

    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: DesignTokens.space2),
          Text(
            value,
            style: DesignTokens.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          SizedBox(height: DesignTokens.space1),
          Text(
            label,
            style: DesignTokens.labelSmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Quest completion celebration
class QuestCompletionCelebration extends StatefulWidget {
  final Quest quest;

  const QuestCompletionCelebration({
    super.key,
    required this.quest,
  });

  @override
  State<QuestCompletionCelebration> createState() =>
      _QuestCompletionCelebrationState();
}

class _QuestCompletionCelebrationState extends State<QuestCompletionCelebration>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );

    _rotateAnimation = Tween<double>(begin: -0.1, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: RotationTransition(
        turns: _rotateAnimation,
        child: Container(
          padding: EdgeInsets.all(DesignTokens.space6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                DesignTokens.success,
                Colors.green.shade600,
              ],
            ),
            borderRadius: BorderRadius.circular(DesignTokens.radiusLG),
            boxShadow: DesignTokens.elevationXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events,
                size: 64,
                color: DesignTokens.neutral0,
              ),
              SizedBox(height: DesignTokens.space4),
              Text(
                'Quest Complete!',
                style: DesignTokens.headlineSmall.copyWith(
                  color: DesignTokens.neutral0,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: DesignTokens.space2),
              Text(
                widget.quest.title,
                textAlign: TextAlign.center,
                style: DesignTokens.bodyLarge.copyWith(
                  color: DesignTokens.neutral0.withValues(alpha: 0.9),
                ),
              ),
              SizedBox(height: DesignTokens.space4),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: DesignTokens.space4,
                  vertical: DesignTokens.space3,
                ),
                decoration: BoxDecoration(
                  color: DesignTokens.neutral0,
                  borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
                ),
                child: Text(
                  '+${widget.quest.xpReward} XP',
                  style: DesignTokens.titleLarge.copyWith(
                    color: DesignTokens.success,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
