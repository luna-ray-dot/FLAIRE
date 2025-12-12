import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/enhanced_battle_service.dart';

/// ELO Rating Badge Widget
/// Displays user's ELO rating with tier indicator
class EloRatingBadge extends StatefulWidget {
  final String? userId;
  final bool compact;
  final bool showChange;
  final int? ratingChange;

  const EloRatingBadge({
    super.key,
    this.userId,
    this.compact = false,
    this.showChange = false,
    this.ratingChange,
  });

  @override
  State<EloRatingBadge> createState() => _EloRatingBadgeState();
}

class _EloRatingBadgeState extends State<EloRatingBadge> {
  final _battleService = EnhancedBattleService();
  bool _isLoading = true;
  int _rating = 1200;
  int _peakRating = 1200;
  int _gamesPlayed = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadEloData();
  }

  Future<void> _loadEloData() async {
    final userId = widget.userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final data = await _battleService.getUserEloData(userId);
      if (mounted) {
        setState(() {
          _rating = (data['rating'] as num?)?.toInt() ?? 1200;
          _peakRating = (data['peakRating'] as num?)?.toInt() ?? _rating;
          _gamesPlayed = (data['gamesPlayed'] as num?)?.toInt() ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.compact
          ? const SizedBox(
              width: 60,
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          : const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    if (_error != null) {
      return const Icon(Icons.error_outline, color: Colors.red, size: 16);
    }

    if (widget.compact) {
      return _buildCompactBadge();
    }

    return _buildFullBadge();
  }

  Widget _buildCompactBadge() {
    final tier = _getTierFromRating(_rating);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            tier.color.withValues(alpha: 0.3),
            tier.color.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tier.color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tier.icon, color: tier.color, size: 14),
          const SizedBox(width: 4),
          Text(
            _rating.toString(),
            style: TextStyle(
              color: tier.color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          if (widget.showChange && widget.ratingChange != null) ...[
            const SizedBox(width: 4),
            _buildRatingChange(widget.ratingChange!),
          ],
        ],
      ),
    );
  }

  Widget _buildFullBadge() {
    final tier = _getTierFromRating(_rating);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tier.color.withValues(alpha: 0.3),
            tier.color.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tier.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          // Tier icon and name
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tier.color, tier.color.withValues(alpha: 0.7)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: tier.color.withValues(alpha: 0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(tier.icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tier.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tier.color,
                    ),
                  ),
                  Text(
                    'Battle Rating',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Rating number with glow
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _rating.toString(),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: tier.color,
                    shadows: [
                      Shadow(
                        color: tier.color.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                if (widget.showChange && widget.ratingChange != null) ...[
                  const SizedBox(width: 8),
                  _buildRatingChange(widget.ratingChange!),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                  'Games', _gamesPlayed.toString(), Icons.sports_esports),
              _buildStatItem(
                  'Peak', _peakRating.toString(), Icons.emoji_events),
              _buildStatItem('Rank', _getRankLabel(), Icons.leaderboard),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingChange(int change) {
    final isPositive = change > 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive ? Icons.arrow_upward : Icons.arrow_downward,
            color: color,
            size: 12,
          ),
          Text(
            '${change.abs()}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.5), size: 16),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  String _getRankLabel() {
    // This would ideally come from the leaderboard position
    final tier = _getTierFromRating(_rating);
    return tier.name.substring(0, 1); // Just show first letter for now
  }

  _EloTier _getTierFromRating(int rating) {
    if (rating >= 2400) {
      return _EloTier(
          'Grandmaster', Icons.military_tech, const Color(0xFFFF4500));
    } else if (rating >= 2100) {
      return _EloTier(
          'Master', Icons.workspace_premium, const Color(0xFF9966CC));
    } else if (rating >= 1800) {
      return _EloTier('Diamond', Icons.diamond, const Color(0xFFB9F2FF));
    } else if (rating >= 1500) {
      return _EloTier('Platinum', Icons.star, const Color(0xFFE5E4E2));
    } else if (rating >= 1200) {
      return _EloTier('Gold', Icons.looks_one, const Color(0xFFFFD700));
    } else if (rating >= 900) {
      return _EloTier('Silver', Icons.looks_two, const Color(0xFFC0C0C0));
    } else {
      return _EloTier('Bronze', Icons.looks_3, const Color(0xFFCD7F32));
    }
  }
}

class _EloTier {
  final String name;
  final IconData icon;
  final Color color;

  _EloTier(this.name, this.icon, this.color);
}
