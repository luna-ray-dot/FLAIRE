import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import '../../services/marketplace/referral_service.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/analytics_charts.dart';

/// Referral Dashboard Screen
/// 
/// Shows user's referral stats, code, and leaderboard
class ReferralDashboardScreen extends StatefulWidget {
  final String userId;

  const ReferralDashboardScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ReferralDashboardScreen> createState() => _ReferralDashboardScreenState();
}

class _ReferralDashboardScreenState extends State<ReferralDashboardScreen>
    with SingleTickerProviderStateMixin {
  final ReferralService _referralService = ReferralService();
  final HapticsService _haptics = HapticsService();

  late TabController _tabController;
  String? _referralCode;
  ReferralStats? _stats;
  List<LeaderboardEntry> _leaderboard = [];
  int? _userRank;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final code = await _referralService.getReferralCode(widget.userId);
      final stats = await _referralService.getReferralStats(widget.userId);
      final leaderboard = await _referralService.getLeaderboard();
      final rank = await _referralService.getUserRank(widget.userId);

      if (mounted) {
        setState(() {
          _referralCode = code;
          _stats = stats;
          _leaderboard = leaderboard;
          _userRank = rank;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                _buildSliverAppBar(),
              ],
              body: TabBarView(
                controller: _tabController,
                children: [
                  _buildStatsTab(),
                  _buildLeaderboardTab(),
                ],
              ),
            ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 340,
      pinned: true,
      backgroundColor: AppTheme.backgroundColor,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Gradient background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.purple.withValues(alpha: 0.3),
                    Colors.blue.withValues(alpha: 0.2),
                    AppTheme.backgroundColor,
                  ],
                ),
              ),
            ),
            // Content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 50),
                    // Title
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.card_giftcard,
                            color: Colors.purple,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Referral Program',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Invite friends, earn rewards',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Referral code card
                    _buildReferralCodeCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: Colors.purple,
        labelColor: Colors.purple,
        unselectedLabelColor: context.textSecondary,
        tabs: const [
          Tab(text: 'My Stats'),
          Tab(text: 'Leaderboard'),
        ],
      ),
    );
  }

  Widget _buildReferralCodeCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.1),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.purple.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Referral Code',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _referralCode ?? 'Loading...',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () {
                      _haptics.lightImpact();
                      if (_referralCode != null) {
                        Clipboard.setData(ClipboardData(text: _referralCode!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code copied!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy, color: Colors.purple),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.purple.withValues(alpha: 0.2),
                    ),
                  ),
                  IconButton(
                    onPressed: _shareCode,
                    icon: const Icon(Icons.share, color: Colors.purple),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.purple.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: context.iconSecondary),
                  const SizedBox(width: 4),
                  Text(
                    'Friends get 50 LP • You get 100 LP per referral',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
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

  Widget _buildStatsTab() {
    if (_stats == null) {
      return const Center(child: Text('No stats available'));
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tier card
          _buildTierCard(),
          const SizedBox(height: 20),

          // Stats grid
          Row(
            children: [
              Expanded(
                child: StatCardWithTrend(
                  title: 'Total Referrals',
                  value: '${_stats!.totalReferrals}',
                  trend: 15.5,
                  icon: Icons.people,
                  color: Colors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCardWithTrend(
                  title: 'LP Earned',
                  value: '${_stats!.totalEarnings}',
                  trend: 25.0,
                  icon: Icons.monetization_on,
                  color: AppTheme.accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCardWithTrend(
                  title: 'Your Rank',
                  value: _userRank != null ? '#$_userRank' : '-',
                  trend: 5.0,
                  icon: Icons.leaderboard,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCardWithTrend(
                  title: 'Next Tier In',
                  value: _stats!.nextTierThreshold > 0
                      ? '${_stats!.nextTierThreshold - _stats!.totalReferrals}'
                      : 'MAX',
                  trend: 0,
                  icon: Icons.trending_up,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Recent referrals
          if (_stats!.referees.isNotEmpty) ...[
            Text(
              'Recent Referrals',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._stats!.referees.take(5).map(_buildRefereeItem),
          ],
        ],
      ),
    );
  }

  Widget _buildTierCard() {
    final tier = _stats!.currentTier;
    final tierColors = _getTierColors(tier);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            tierColors['primary']!.withValues(alpha: 0.3),
            tierColors['secondary']!.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: tierColors['primary']!.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  tierColors['primary']!,
                  tierColors['secondary']!,
                ],
              ),
            ),
            child: Icon(
              _getTierIcon(tier),
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${tier.name.toUpperCase()} TIER',
                  style: TextStyle(
                    color: tierColors['primary'],
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getTierBenefit(tier),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 8),
                // Progress to next tier
                if (_stats!.nextTierThreshold > 0) ...[
                  LinearProgressIndicator(
                    value: _stats!.totalReferrals / _stats!.nextTierThreshold,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(tierColors['primary']!),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_stats!.totalReferrals}/${_stats!.nextTierThreshold} to next tier',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefereeItem(ReferredUser referee) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.purple.withValues(alpha: 0.2),
            child: Text(
              referee.displayName[0].toUpperCase(),
              style: const TextStyle(color: Colors.purple),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  referee.displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Joined ${_formatDate(referee.joinedAt)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '+${referee.rewardEarned} LP',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _leaderboard.length,
        itemBuilder: (context, index) {
          final entry = _leaderboard[index];
          final isCurrentUser = entry.userId == widget.userId;
          final tierColors = _getTierColors(entry.tier);

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: isCurrentUser
                  ? LinearGradient(
                      colors: [
                        Colors.purple.withValues(alpha: 0.2),
                        Colors.blue.withValues(alpha: 0.1),
                      ],
                    )
                  : null,
              color: isCurrentUser ? null : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: isCurrentUser
                  ? Border.all(color: Colors.purple.withValues(alpha: 0.5))
                  : null,
            ),
            child: Row(
              children: [
                // Rank
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: entry.rank <= 3
                        ? _getRankColor(entry.rank).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: entry.rank <= 3
                        ? Icon(
                            Icons.emoji_events,
                            color: _getRankColor(entry.rank),
                            size: 20,
                          )
                        : Text(
                            '#${entry.rank}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                // User info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            entry.displayName,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                          if (isCurrentUser) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.purple.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'YOU',
                                style: TextStyle(
                                  color: Colors.purple,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            _getTierIcon(entry.tier),
                            size: 12,
                            color: tierColors['primary'],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entry.tier.name.toUpperCase(),
                            style: TextStyle(
                              color: tierColors['primary'],
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Referral count
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${entry.referralCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'referrals',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _shareCode() {
    _haptics.lightImpact();
    // Would integrate with share_plus package
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Share: Use code $_referralCode to get 50 LP!')),
    );
  }

  Map<String, Color> _getTierColors(ReferralTier tier) {
    switch (tier) {
      case ReferralTier.bronze:
        return {'primary': Colors.brown, 'secondary': Colors.brown.shade300};
      case ReferralTier.silver:
        return {'primary': Colors.grey.shade400, 'secondary': Colors.grey.shade300};
      case ReferralTier.gold:
        return {'primary': Colors.amber, 'secondary': Colors.amber.shade300};
      case ReferralTier.platinum:
        return {'primary': Colors.blueGrey.shade300, 'secondary': Colors.blueGrey.shade200};
      case ReferralTier.diamond:
        return {'primary': Colors.cyan, 'secondary': Colors.lightBlue};
    }
  }

  IconData _getTierIcon(ReferralTier tier) {
    switch (tier) {
      case ReferralTier.bronze:
        return Icons.military_tech;
      case ReferralTier.silver:
        return Icons.military_tech;
      case ReferralTier.gold:
        return Icons.emoji_events;
      case ReferralTier.platinum:
        return Icons.diamond;
      case ReferralTier.diamond:
        return Icons.auto_awesome;
    }
  }

  String _getTierBenefit(ReferralTier tier) {
    switch (tier) {
      case ReferralTier.bronze:
        return '+100 LP per referral';
      case ReferralTier.silver:
        return '+150 LP per referral';
      case ReferralTier.gold:
        return '+200 LP per referral';
      case ReferralTier.platinum:
        return '+300 LP per referral';
      case ReferralTier.diamond:
        return '+500 LP per referral';
    }
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey.shade400;
      case 3:
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}

