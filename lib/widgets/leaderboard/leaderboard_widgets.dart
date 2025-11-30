import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/design_tokens.dart';
import '../../services/global_leaderboard_service.dart';
import '../../navigation/app_router.dart';
import '../common/verified_badge.dart';

/// Leaderboard UI widgets
///
/// Features:
/// - Leaderboard list
/// - User rank card
/// - Category selector
/// - Time period filter
/// - Friend filter

/// Leaderboard screen
class LeaderboardWidget extends StatefulWidget {
  const LeaderboardWidget({super.key});

  @override
  State<LeaderboardWidget> createState() => _LeaderboardWidgetState();
}

class _LeaderboardWidgetState extends State<LeaderboardWidget> {
  LeaderboardCategory _selectedCategory = LeaderboardCategory.totalXP;
  TimePeriod _selectedPeriod = TimePeriod.allTime;
  bool _friendsOnly = false;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    final service =
        Provider.of<GlobalLeaderboardService>(context, listen: false);
    await service.fetchLeaderboard(
      _selectedCategory,
      _selectedPeriod,
      friendsOnly: _friendsOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<GlobalLeaderboardService>(context);
    final leaderboard =
        service.getLeaderboard(_selectedCategory, _selectedPeriod);

    return Column(
      children: [
        // Header with filters
        Container(
          padding: EdgeInsets.all(DesignTokens.space4),
          decoration: BoxDecoration(
            color: DesignTokens.backgroundElevated,
            boxShadow: [DesignTokens.shadowSM],
          ),
          child: Column(
            children: [
              Text(
                'Leaderboards',
                style: DesignTokens.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: DesignTokens.space3),

              // Category selector
              _CategorySelector(
                selectedCategory: _selectedCategory,
                onSelect: (category) {
                  setState(() => _selectedCategory = category);
                  _loadLeaderboard();
                },
              ),

              SizedBox(height: DesignTokens.space3),

              // Period and friend filters
              Row(
                children: [
                  Expanded(
                    child: _PeriodSelector(
                      selectedPeriod: _selectedPeriod,
                      onSelect: (period) {
                        setState(() => _selectedPeriod = period);
                        _loadLeaderboard();
                      },
                    ),
                  ),
                  SizedBox(width: DesignTokens.space2),
                  _FriendFilterChip(
                    enabled: _friendsOnly,
                    onToggle: () {
                      setState(() => _friendsOnly = !_friendsOnly);
                      _loadLeaderboard();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        // Current user rank card
        if (leaderboard != null && leaderboard.getCurrentUserEntry() != null)
          CurrentUserRankCard(
            entry: leaderboard.getCurrentUserEntry()!,
            totalEntries: leaderboard.totalEntries,
            service: service,
          ),

        // Leaderboard list
        Expanded(
          child: service.isLoading
              ? Center(child: CircularProgressIndicator())
              : leaderboard == null
                  ? Center(
                      child: Text(
                        'No data available',
                        style: DesignTokens.bodyMedium.copyWith(
                          color: DesignTokens.textSecondary,
                        ),
                      ),
                    )
                  : LeaderboardList(
                      entries: leaderboard.entries,
                      category: _selectedCategory,
                    ),
        ),
      ],
    );
  }
}

class _CategorySelector extends StatelessWidget {
  final LeaderboardCategory selectedCategory;
  final Function(LeaderboardCategory) onSelect;

  const _CategorySelector({
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: LeaderboardCategory.values.map((category) {
          final isSelected = category == selectedCategory;
          return Padding(
            padding: EdgeInsets.only(right: DesignTokens.space2),
            child: _CategoryChip(
              category: category,
              isSelected: isSelected,
              onTap: () => onSelect(category),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final LeaderboardCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final service =
        Provider.of<GlobalLeaderboardService>(context, listen: false);
    final name = service.getCategoryDisplayName(category);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: DesignTokens.space3,
          vertical: DesignTokens.space2,
        ),
        decoration: BoxDecoration(
          color: isSelected ? DesignTokens.primary : DesignTokens.neutral200,
          borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        ),
        child: Text(
          name,
          style: DesignTokens.bodyMedium.copyWith(
            color:
                isSelected ? DesignTokens.neutral0 : DesignTokens.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final TimePeriod selectedPeriod;
  final Function(TimePeriod) onSelect;

  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final service =
        Provider.of<GlobalLeaderboardService>(context, listen: false);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: DesignTokens.space2),
      decoration: BoxDecoration(
        color: DesignTokens.neutral200,
        borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TimePeriod>(
          value: selectedPeriod,
          isDense: true,
          items: TimePeriod.values.map((period) {
            return DropdownMenuItem(
              value: period,
              child: Text(
                service.getPeriodDisplayName(period),
                style: DesignTokens.bodySmall,
              ),
            );
          }).toList(),
          onChanged: (period) {
            if (period != null) onSelect(period);
          },
        ),
      ),
    );
  }
}

class _FriendFilterChip extends StatelessWidget {
  final bool enabled;
  final VoidCallback onToggle;

  const _FriendFilterChip({
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: DesignTokens.space3,
          vertical: DesignTokens.space2,
        ),
        decoration: BoxDecoration(
          color: enabled ? DesignTokens.primary : DesignTokens.neutral200,
          borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people,
              size: 16,
              color: enabled ? DesignTokens.neutral0 : DesignTokens.textPrimary,
            ),
            SizedBox(width: DesignTokens.space1),
            Text(
              'Friends',
              style: DesignTokens.bodySmall.copyWith(
                color:
                    enabled ? DesignTokens.neutral0 : DesignTokens.textPrimary,
                fontWeight: enabled ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Current user rank card
class CurrentUserRankCard extends StatelessWidget {
  final LeaderboardEntry entry;
  final int totalEntries;
  final GlobalLeaderboardService service;

  const CurrentUserRankCard({
    super.key,
    required this.entry,
    required this.totalEntries,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final percentile = service.getRankPercentile(entry.rank, totalEntries);

    return Container(
      margin: EdgeInsets.all(DesignTokens.space4),
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            DesignTokens.primary,
            DesignTokens.primary.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationLG,
      ),
      child: Row(
        children: [
          _RankBadge(rank: entry.rank, large: true),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Rank',
                  style: DesignTokens.bodySmall.copyWith(
                    color: DesignTokens.neutral0.withValues(alpha: 0.8),
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  entry.score.toString(),
                  style: DesignTokens.headlineSmall.copyWith(
                    color: DesignTokens.neutral0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  'Top ${percentile.toInt()}%',
                  style: DesignTokens.labelSmall.copyWith(
                    color: DesignTokens.neutral0.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          _RankChangeIndicator(entry: entry),
        ],
      ),
    );
  }
}

/// Leaderboard list
class LeaderboardList extends StatelessWidget {
  final List<LeaderboardEntry> entries;
  final LeaderboardCategory category;

  const LeaderboardList({
    super.key,
    required this.entries,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.all(DesignTokens.space4),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        return LeaderboardEntryCard(
          entry: entries[index],
          category: category,
        );
      },
    );
  }
}

/// Leaderboard entry card
class LeaderboardEntryCard extends StatelessWidget {
  final LeaderboardEntry entry;
  final LeaderboardCategory category;
  final VoidCallback? onTap;

  const LeaderboardEntryCard({
    super.key,
    required this.entry,
    required this.category,
    this.onTap,
  });

  void _viewUserProfile(BuildContext context) {
    if (onTap != null) {
      onTap!();
    } else {
      Navigator.pushNamed(
        context,
        AppRouter.userProfileRoute,
        arguments: {'userId': entry.userId},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTopThree = entry.rank <= 3;

    return InkWell(
      onTap: () => _viewUserProfile(context),
      borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
      child: Container(
        margin: EdgeInsets.only(bottom: DesignTokens.space2),
        padding: EdgeInsets.all(DesignTokens.space3),
        decoration: BoxDecoration(
          color: entry.isCurrentUser
              ? DesignTokens.primary.withValues(alpha: 0.1)
              : (isTopThree
                  ? DesignTokens.warning.withValues(alpha: 0.1)
                  : DesignTokens.backgroundElevated),
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          border: Border.all(
            color: entry.isCurrentUser
                ? DesignTokens.primary
                : (isTopThree
                    ? DesignTokens.warning.withValues(alpha: 0.3)
                    : DesignTokens.neutral200),
          ),
        ),
        child: Row(
          children: [
            _RankBadge(rank: entry.rank, isTopThree: isTopThree),
            SizedBox(width: DesignTokens.space3),
            _UserAvatar(entry: entry),
            SizedBox(width: DesignTokens.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.username,
                          style: DesignTokens.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (entry.isVerifiedCreator) const VerifiedBadge.small(),
                      if (entry.isFriend) ...[
                        SizedBox(width: DesignTokens.space2),
                        Icon(
                          Icons.people,
                          size: 14,
                          color: DesignTokens.info,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: DesignTokens.space1),
                  Text(
                    'Level ${entry.metadata['level'] ?? 1}',
                    style: DesignTokens.bodySmall.copyWith(
                      color: DesignTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  entry.score.toString(),
                  style: DesignTokens.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                _RankChangeIndicator(entry: entry, compact: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;
  final bool isTopThree;
  final bool large;

  const _RankBadge({
    required this.rank,
    this.isTopThree = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = large ? 48.0 : 40.0;
    final fontSize = large ? 16.0 : 14.0;

    Color color;
    if (rank == 1) {
      color = Colors.amber;
    } else if (rank == 2) {
      color = Colors.grey.shade400;
    } else if (rank == 3) {
      color = Colors.brown.shade300;
    } else {
      color = DesignTokens.neutral300;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: isTopThree
            ? Icon(
                Icons.emoji_events,
                color: DesignTokens.neutral0,
                size: fontSize + 4,
              )
            : Text(
                '#$rank',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: DesignTokens.textPrimary,
                ),
              ),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final LeaderboardEntry entry;

  const _UserAvatar({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: DesignTokens.primary.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          entry.username[0].toUpperCase(),
          style: DesignTokens.titleMedium.copyWith(
            color: DesignTokens.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _RankChangeIndicator extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool compact;

  const _RankChangeIndicator({
    required this.entry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final change = entry.rankChange;
    IconData icon;
    Color color;

    if (change > 0) {
      icon = Icons.arrow_upward;
      color = DesignTokens.success;
    } else if (change < 0) {
      icon = Icons.arrow_downward;
      color = DesignTokens.error;
    } else {
      icon = Icons.remove;
      color = DesignTokens.textTertiary;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? DesignTokens.space2 : DesignTokens.space3,
        vertical: DesignTokens.space1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          if (change != 0) ...[
            SizedBox(width: DesignTokens.space1),
            Text(
              change.abs().toString(),
              style:
                  (compact ? DesignTokens.labelSmall : DesignTokens.bodySmall)
                      .copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
