import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';
import '../../models/enhanced_battle.dart';

/// Upcoming Battles Card for Dashboard
class UpcomingBattlesCard extends StatelessWidget {
  const UpcomingBattlesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;

    if (userId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('enhanced_battles')
          .where('status', isEqualTo: 'active')
          .where('participants', arrayContains: userId)
          .orderBy('startTime', descending: false)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildLoadingState();
        }

        final battles = snapshot.data!.docs
            .map((doc) =>
                EnhancedBattle.fromMap(doc.data() as Map<String, dynamic>))
            .toList();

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
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.orange.shade400,
                          Colors.red.shade600,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    ),
                    child: const Icon(
                      Icons.sports_kabaddi,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  AppTheme.gradientText(
                    'Upcoming Battles',
                    style: AppTheme.headline5.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.battleLobbyRoute);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Battles List
              if (battles.isEmpty)
                _buildEmptyState(context)
              else
                ...battles.map((battle) => _BattleItem(
                      battle: battle,
                      onTap: () => _navigateToBattle(context, battle),
                    )),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.borderColor,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.sports_kabaddi,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No Active Battles',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Join or create a battle to compete with others!',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingM),
          ElevatedButton.icon(
            onPressed: () {
              AppRouter.pushNamed(context, AppRouter.battleLobbyRoute);
            },
            icon: const Icon(Icons.add),
            label: const Text('Join Battle'),
          ),
        ],
      ),
    );
  }

  void _navigateToBattle(BuildContext context, EnhancedBattle battle) {
    // Navigate to battle screen
    AppRouter.pushNamed(
      context,
      AppRouter.battleRoute,
      arguments: {'battleId': battle.id},
    );
  }
}

/// Individual Battle Item
class _BattleItem extends StatelessWidget {
  final EnhancedBattle battle;
  final VoidCallback onTap;

  const _BattleItem({
    required this.battle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final startTime = battle.startedAt ?? battle.createdAt;
    final timeUntilStart = startTime.difference(now);
    final isStartingSoon = timeUntilStart.inHours < 1;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      decoration: BoxDecoration(
        gradient: isStartingSoon
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.orange.shade50,
                  Colors.red.shade50,
                ],
              )
            : null,
        color: isStartingSoon ? null : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: isStartingSoon ? Colors.orange.shade300 : AppTheme.borderColor,
          width: isStartingSoon ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            child: Row(
              children: [
                // Battle Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.orange.shade400,
                        Colors.red.shade600,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(width: AppTheme.spacingM),

                // Battle Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        battle.name,
                        style: AppTheme.labelLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppTheme.spacingXS),
                      Row(
                        children: [
                          Icon(
                            Icons.people,
                            size: 14,
                            color: AppTheme.textTertiary,
                          ),
                          const SizedBox(width: AppTheme.spacingXS),
                          Text(
                            '${battle.participants.length} players',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacingM),
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: AppTheme.textTertiary,
                          ),
                          const SizedBox(width: AppTheme.spacingXS),
                          Text(
                            _formatTimeUntilStart(timeUntilStart),
                            style: AppTheme.bodySmall.copyWith(
                              color: isStartingSoon
                                  ? Colors.orange.shade700
                                  : AppTheme.textSecondary,
                              fontWeight: isStartingSoon
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Arrow Icon
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppTheme.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimeUntilStart(Duration duration) {
    if (duration.isNegative) {
      return 'Live Now!';
    } else if (duration.inMinutes < 1) {
      return 'Starting soon!';
    } else if (duration.inHours < 1) {
      return 'In ${duration.inMinutes}m';
    } else if (duration.inDays < 1) {
      return 'In ${duration.inHours}h';
    } else {
      return 'In ${duration.inDays}d';
    }
  }
}
