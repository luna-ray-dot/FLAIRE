import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/battle_statistics.dart';
import '../../navigation/app_router.dart';

/// Single battle history card
class BattleHistoryCard extends StatelessWidget {
  final BattleHistoryItem battle;
  final VoidCallback? onTap;
  final Function(String opponentId)? onOpponentTap;

  const BattleHistoryCard({
    super.key,
    required this.battle,
    this.onTap,
    this.onOpponentTap,
  });

  void _viewOpponentProfile(BuildContext context) {
    if (onOpponentTap != null) {
      onOpponentTap!(battle.opponentId);
    } else {
      Navigator.pushNamed(
        context,
        AppRouter.userProfileRoute,
        arguments: {'userId': battle.opponentId},
      );
    }
  }

  Color _getResultColor(BuildContext context) {
    switch (battle.result) {
      case BattleResult.win:
        return Colors.green;
      case BattleResult.loss:
        return Colors.red;
      case BattleResult.draw:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Opponent info + result
              Row(
                children: [
                  // Opponent avatar - tappable to view profile
                  GestureDetector(
                    onTap: () => _viewOpponentProfile(context),
                    child: OpponentAvatar(
                      photoURL: battle.opponentPhotoURL,
                      name: battle.opponentName,
                      size: 48,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Opponent name + subject - tappable to view profile
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _viewOpponentProfile(context),
                              child: Text(
                                'vs. ${battle.opponentName}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                            if (battle.wasPerfectGame) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: Colors.amber,
                                    width: 1,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '💯',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'PERFECT',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${battle.subject} • ${battle.difficulty}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color
                                        ?.withValues(alpha: 0.7),
                                  ),
                        ),
                      ],
                    ),
                  ),
                  // Result icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getResultColor(context).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      battle.resultIcon,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Score comparison
              Row(
                children: [
                  Expanded(
                    child: _ScoreDisplay(
                      label: 'You',
                      score: battle.myScore,
                      isWinner: battle.result == BattleResult.win,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'vs',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.color
                              ?.withValues(alpha: 0.5),
                        ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ScoreDisplay(
                      label: battle.opponentName,
                      score: battle.opponentScore,
                      isWinner: battle.result == BattleResult.loss,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Stats row
              Row(
                children: [
                  _StatChip(
                    icon: Icons.check_circle_outline,
                    label:
                        '${battle.questionsCorrect}/${battle.totalQuestions}',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  _StatChip(
                    icon: Icons.percent,
                    label: '${battle.accuracy.toStringAsFixed(1)}%',
                    color: Colors.green,
                  ),
                  const SizedBox(width: 8),
                  _StatChip(
                    icon: Icons.star_outline,
                    label: '+${battle.xpEarned} XP',
                    color: Colors.amber,
                  ),
                  const Spacer(),
                  Text(
                    battle.relativeTime,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.color
                              ?.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Score display widget
class _ScoreDisplay extends StatelessWidget {
  final String label;
  final int score;
  final bool isWinner;

  const _ScoreDisplay({
    required this.label,
    required this.score,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner
            ? Colors.green.withValues(alpha: 0.1)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isWinner
              ? Colors.green
              : Theme.of(context).dividerColor.withValues(alpha: 0.3),
          width: isWinner ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.color
                      ?.withValues(alpha: 0.7),
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            score.toString(),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isWinner ? Colors.green : null,
                ),
          ),
        ],
      ),
    );
  }
}

/// Stat chip widget
class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable list of battle history
class BattleHistoryList extends StatelessWidget {
  final List<BattleHistoryItem> battles;
  final bool isLoading;
  final VoidCallback? onLoadMore;
  final Function(BattleHistoryItem)? onBattleTap;

  const BattleHistoryList({
    super.key,
    required this.battles,
    this.isLoading = false,
    this.onLoadMore,
    this.onBattleTap,
  });

  @override
  Widget build(BuildContext context) {
    if (battles.isEmpty && !isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_esports_outlined,
              size: 64,
              color: Theme.of(context).disabledColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No battles yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Play your first battle to see history here!',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: battles.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == battles.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }

        return BattleHistoryCard(
          battle: battles[index],
          onTap:
              onBattleTap != null ? () => onBattleTap!(battles[index]) : null,
        );
      },
    );
  }
}

/// Opponent avatar with fallback
class OpponentAvatar extends StatelessWidget {
  final String? photoURL;
  final String name;
  final double size;

  const OpponentAvatar({
    super.key,
    this.photoURL,
    required this.name,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    if (photoURL != null && photoURL!.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundImage: CachedNetworkImageProvider(photoURL!),
      );
    }

    // Fallback to initials
    final initials = name.isNotEmpty
        ? name.split(' ').take(2).map((n) => n[0]).join().toUpperCase()
        : '?';

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: _getColorFromName(name),
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size / 2.5,
        ),
      ),
    );
  }

  Color _getColorFromName(String name) {
    final colors = [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.orange,
    ];

    final hash = name.codeUnits.fold<int>(0, (prev, curr) => prev + curr);
    return colors[hash % colors.length];
  }
}

/// Filter chips for battle history
class BattleFilterChips extends StatelessWidget {
  final String? selectedSubject;
  final BattleResult? selectedResult;
  final List<String> subjects;
  final Function(String?) onSubjectChanged;
  final Function(BattleResult?) onResultChanged;

  const BattleFilterChips({
    super.key,
    this.selectedSubject,
    this.selectedResult,
    required this.subjects,
    required this.onSubjectChanged,
    required this.onResultChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // All battles chip
          FilterChip(
            label: const Text('All'),
            selected: selectedSubject == null && selectedResult == null,
            onSelected: (selected) {
              if (selected) {
                onSubjectChanged(null);
                onResultChanged(null);
              }
            },
          ),
          const SizedBox(width: 8),
          // Result filters
          FilterChip(
            label: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🏆'),
                SizedBox(width: 4),
                Text('Wins'),
              ],
            ),
            selected: selectedResult == BattleResult.win,
            onSelected: (selected) {
              onResultChanged(selected ? BattleResult.win : null);
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('😢'),
                SizedBox(width: 4),
                Text('Losses'),
              ],
            ),
            selected: selectedResult == BattleResult.loss,
            onSelected: (selected) {
              onResultChanged(selected ? BattleResult.loss : null);
            },
          ),
          const SizedBox(width: 8),
          // Subject filters
          ...subjects.map((subject) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(subject),
                  selected: selectedSubject == subject,
                  onSelected: (selected) {
                    onSubjectChanged(selected ? subject : null);
                  },
                ),
              )),
        ],
      ),
    );
  }
}
