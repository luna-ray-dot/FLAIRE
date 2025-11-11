import 'package:flutter/material.dart';
import '../../../models/enhanced_battle.dart';
import '../../../widgets/ui/glass_card.dart';

/// 🚀 P1.1 Task 6: Reusable Battle Card Widget
///
/// A beautiful, interactive battle card component that can be used
/// throughout the app for displaying battle information.
///
/// Features:
/// - Rich battle information display
/// - Difficulty color coding
/// - Player count with "spots left" warning
/// - Join/Full button with state
/// - Customizable tap handlers
/// - Responsive design
/// - Glass morphism styling
class BattleCardWidget extends StatelessWidget {
  final EnhancedBattle battle;
  final VoidCallback? onTap;
  final VoidCallback? onJoin;
  final bool showJoinButton;
  final bool compact;

  const BattleCardWidget({
    super.key,
    required this.battle,
    this.onTap,
    this.onJoin,
    this.showJoinButton = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final participantCount = battle.participants.length;
    final spotsLeft = battle.maxPlayers - participantCount;
    final isFull = spotsLeft <= 0;

    return GlassCard(
      child: InkWell(
        onTap: isFull ? null : (onTap ?? onJoin),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              _buildHeader(),

              if (!compact) ...[
                const SizedBox(height: 16),
                // Stats chips
                _buildStatsChips(),
              ],

              const SizedBox(height: 16),

              // Players and join button
              _buildFooter(participantCount, spotsLeft, isFull),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Battle icon
        Container(
          width: compact ? 40 : 50,
          height: compact ? 40 : 50,
          decoration: BoxDecoration(
            color:
                _getDifficultyColor(battle.difficulty).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getBattleIcon(battle.type),
            color: _getDifficultyColor(battle.difficulty),
            size: compact ? 22 : 28,
          ),
        ),

        const SizedBox(width: 12),

        // Battle info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                battle.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 16 : 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                battle.subject,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: compact ? 12 : 14,
                ),
              ),
            ],
          ),
        ),

        // Difficulty badge
        _buildDifficultyBadge(battle.difficulty),
      ],
    );
  }

  Widget _buildStatsChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildStatChip(
          Icons.quiz,
          '${battle.questionCount} Questions',
        ),
        _buildStatChip(
          Icons.timer,
          '${battle.timePerQuestion}s each',
        ),
        _buildStatChip(
          Icons.speed,
          battle.mode == BattleMode.turnBased ? 'Turn-Based' : 'Simultaneous',
        ),
      ],
    );
  }

  Widget _buildFooter(int participantCount, int spotsLeft, bool isFull) {
    return Row(
      children: [
        // Player count
        Expanded(
          child: Row(
            children: [
              const Icon(Icons.people, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Text(
                '$participantCount/${battle.maxPlayers} Players',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              if (spotsLeft <= 3 && spotsLeft > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$spotsLeft left!',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Join button
        if (showJoinButton)
          ElevatedButton.icon(
            onPressed: isFull ? null : onJoin,
            icon: Icon(isFull ? Icons.block : Icons.login, size: 18),
            label: Text(isFull ? 'Full' : 'Join'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isFull ? Colors.grey : Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDifficultyBadge(BattleDifficulty difficulty) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getDifficultyColor(difficulty),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        difficulty.displayName,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(BattleDifficulty difficulty) {
    switch (difficulty) {
      case BattleDifficulty.easy:
        return Colors.green;
      case BattleDifficulty.medium:
        return Colors.orange;
      case BattleDifficulty.hard:
        return Colors.red;
      case BattleDifficulty.mixed:
        return Colors.purple;
    }
  }

  IconData _getBattleIcon(BattleType type) {
    switch (type) {
      case BattleType.quick:
        return Icons.flash_on;
      case BattleType.library:
        return Icons.library_books;
    }
  }
}

/// Compact variant of the battle card for lists/grids
class BattleCardCompact extends StatelessWidget {
  final EnhancedBattle battle;
  final VoidCallback? onTap;

  const BattleCardCompact({
    super.key,
    required this.battle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BattleCardWidget(
      battle: battle,
      onTap: onTap,
      showJoinButton: false,
      compact: true,
    );
  }
}
