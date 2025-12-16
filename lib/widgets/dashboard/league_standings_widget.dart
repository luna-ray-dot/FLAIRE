import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/dashboard_2_service.dart';
import '../../navigation/app_router.dart';

/// League Standings Widget
/// Shows current league position, XP ranking, and promotion/demotion zone
class LeagueStandingsWidget extends StatefulWidget {
  const LeagueStandingsWidget({super.key});

  @override
  State<LeagueStandingsWidget> createState() => _LeagueStandingsWidgetState();
}

class _LeagueStandingsWidgetState extends State<LeagueStandingsWidget> {
  final _dashboardService = Dashboard2Service();
  bool _isLoading = true;
  LeagueData? _leagueData;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLeagueData();
  }

  Future<void> _loadLeagueData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      setState(() => _isLoading = true);

      final data = await _dashboardService.getLeagueData(user.uid);

      if (mounted) {
        setState(() {
          _leagueData = data;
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
    return GestureDetector(
      onTap: () {
        // Navigate to full leaderboard
        AppRouter.pushNamed(context, AppRouter.leaderboardRoute);
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _getLeagueColor().withValues(alpha: 0.3),
              _getLeagueColor().withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _getLeagueColor().withValues(alpha: 0.3),
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _error != null
                ? Center(
                    child: Text(
                      'Failed to load league',
                      style: TextStyle(color: Colors.red.shade300),
                    ),
                  )
                : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (_leagueData == null) return const SizedBox.shrink();

    return Column(
      children: [
        // League header
        Row(
          children: [
            // League icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _getLeagueColor(),
                    _getLeagueColor().withValues(alpha: 0.7),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _getLeagueColor().withValues(alpha: 0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  _getLeagueIcon(),
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),

            const SizedBox(width: 12),

            // League name and rank
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _leagueData!.currentLeague.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _getLeagueColor(),
                    ),
                  ),
                  Text(
                    '#${_leagueData!.userRank} of ${_leagueData!.totalParticipants}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),

            // XP this week
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bolt,
                      color: Colors.amber,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_leagueData!.weeklyXP}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
                Text(
                  'XP this week',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Progress bar showing position in league
        _buildProgressBar(),

        const SizedBox(height: 12),

        // Promotion/Demotion zone info
        _buildZoneInfo(),

        // Time remaining
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.access_time,
              color: Colors.white.withValues(alpha: 0.5),
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              _getTimeRemaining(),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    final total = _leagueData!.totalParticipants;
    final rank = _leagueData!.userRank;
    final promotionZone = _leagueData!.promotionZone; // top 10%

    // Safety check: prevent division by zero
    if (total <= 0) {
      return Container(
        height: 24,
        decoration: BoxDecoration(
          color: Colors.grey.shade800,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'No participants',
            style: TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ),
      );
    }

    return Container(
      height: 24,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          // Promotion zone (green)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: ((promotionZone / total).clamp(0.0, 1.0)) *
                  MediaQuery.of(context).size.width *
                  0.6,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade600, Colors.green.shade400],
                ),
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(12)),
              ),
            ),
          ),

          // Demotion zone (red)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: ((_leagueData!.demotionZone / total).clamp(0.0, 1.0)) *
                  MediaQuery.of(context).size.width *
                  0.6,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red.shade400, Colors.red.shade600],
                ),
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(12)),
              ),
            ),
          ),

          // Current position marker
          Positioned(
            left: (((rank - 1) / total).clamp(0.0, 1.0)) *
                (MediaQuery.of(context).size.width * 0.6 - 32),
            top: 2,
            bottom: 2,
            child: Container(
              width: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.person,
                  color: Colors.black87,
                  size: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneInfo() {
    final rank = _leagueData!.userRank;
    final promotionZone = _leagueData!.promotionZone;
    final demotionStart =
        _leagueData!.totalParticipants - _leagueData!.demotionZone;

    String message;
    Color color;
    IconData icon;

    if (rank <= promotionZone) {
      message = 'Promotion Zone! Keep it up!';
      color = Colors.green;
      icon = Icons.arrow_upward;
    } else if (rank >= demotionStart) {
      final xpNeeded = _leagueData!.xpToNextRank;
      message = 'Demotion Zone! Need $xpNeeded more XP';
      color = Colors.red;
      icon = Icons.arrow_downward;
    } else {
      final xpToPromotion = _leagueData!.xpToNextRank;
      message = '$xpToPromotion XP to next rank';
      color = Colors.blue;
      icon = Icons.trending_up;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            message,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeRemaining() {
    final now = DateTime.now();
    final endOfWeek = now.add(Duration(days: 7 - now.weekday));
    final endDate =
        DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day, 23, 59, 59);
    final remaining = endDate.difference(now);

    if (remaining.inDays > 0) {
      return '${remaining.inDays}d ${remaining.inHours % 24}h left';
    } else if (remaining.inHours > 0) {
      return '${remaining.inHours}h ${remaining.inMinutes % 60}m left';
    } else {
      return '${remaining.inMinutes}m left';
    }
  }

  Color _getLeagueColor() {
    if (_leagueData == null) return Colors.grey;

    switch (_leagueData!.currentLeague) {
      case LeagueTier.bronze:
        return const Color(0xFFCD7F32);
      case LeagueTier.silver:
        return const Color(0xFFC0C0C0);
      case LeagueTier.gold:
        return const Color(0xFFFFD700);
      case LeagueTier.platinum:
        return const Color(0xFFE5E4E2);
      case LeagueTier.diamond:
        return const Color(0xFFB9F2FF);
      case LeagueTier.master:
        return const Color(0xFF9966CC);
      case LeagueTier.grandmaster:
        return const Color(0xFFFF4500);
    }
  }

  IconData _getLeagueIcon() {
    if (_leagueData == null) return Icons.emoji_events;

    switch (_leagueData!.currentLeague) {
      case LeagueTier.bronze:
        return Icons.looks_3;
      case LeagueTier.silver:
        return Icons.looks_two;
      case LeagueTier.gold:
        return Icons.looks_one;
      case LeagueTier.platinum:
        return Icons.star;
      case LeagueTier.diamond:
        return Icons.diamond;
      case LeagueTier.master:
        return Icons.workspace_premium;
      case LeagueTier.grandmaster:
        return Icons.military_tech;
    }
  }
}
