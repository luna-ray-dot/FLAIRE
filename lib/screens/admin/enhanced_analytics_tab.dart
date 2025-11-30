import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/admin/enhanced_admin_service.dart';
import '../../theme/app_theme.dart';

/// 📊 Enhanced Analytics Tab
/// Comprehensive app analytics view for the Super Admin Dashboard
class EnhancedAnalyticsTab extends StatefulWidget {
  const EnhancedAnalyticsTab({super.key});

  @override
  State<EnhancedAnalyticsTab> createState() => _EnhancedAnalyticsTabState();
}

class _EnhancedAnalyticsTabState extends State<EnhancedAnalyticsTab> {
  final EnhancedAdminService _service = EnhancedAdminService();
  AppAnalytics? _analytics;
  BattleStats? _battleStats;
  MarketplaceAnalytics? _marketplaceAnalytics;
  GroupStats? _groupStats;
  List<TopCreator> _topCreators = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _service.getAppAnalytics(),
        _service.getBattleStats(),
        _service.getMarketplaceAnalytics(),
        _service.getGroupStats(),
        _service.getTopCreators(),
      ]);

      setState(() {
        _analytics = results[0] as AppAnalytics;
        _battleStats = results[1] as BattleStats;
        _marketplaceAnalytics = results[2] as MarketplaceAnalytics;
        _groupStats = results[3] as GroupStats;
        _topCreators = results[4] as List<TopCreator>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primaryColor),
            SizedBox(height: 16),
            Text('Loading analytics...',
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAllData,
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLastUpdated(),
            const SizedBox(height: 16),
            _buildOverviewSection(),
            const SizedBox(height: 24),
            _buildUserMetricsSection(),
            const SizedBox(height: 24),
            _buildContentMetricsSection(),
            const SizedBox(height: 24),
            _buildBattleMetricsSection(),
            const SizedBox(height: 24),
            _buildMarketplaceSection(),
            const SizedBox(height: 24),
            _buildGroupsSection(),
            const SizedBox(height: 24),
            _buildTopCreatorsSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildLastUpdated() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time, size: 16, color: Colors.white54),
          const SizedBox(width: 8),
          Text(
            'Last updated: ${DateFormat('MMM d, HH:mm').format(_analytics?.lastUpdated ?? DateTime.now())}',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('📊 Overview', Icons.dashboard),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildOverviewCard(
              'Total Users',
              '${_analytics?.totalUsers ?? 0}',
              Icons.people,
              Colors.blue,
              '+${_analytics?.newUsersToday ?? 0} today',
            ),
            const SizedBox(width: 12),
            _buildOverviewCard(
              'Active Today',
              '${_analytics?.dailyActiveUsers ?? 0}',
              Icons.trending_up,
              Colors.green,
              '${((_analytics?.dailyActiveUsers ?? 0) / (_analytics?.totalUsers ?? 1) * 100).toStringAsFixed(1)}% DAU',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildOverviewCard(
              'Weekly Active',
              '${_analytics?.weeklyActiveUsers ?? 0}',
              Icons.calendar_today,
              Colors.orange,
              '${((_analytics?.weeklyActiveUsers ?? 0) / (_analytics?.totalUsers ?? 1) * 100).toStringAsFixed(1)}% WAU',
            ),
            const SizedBox(width: 12),
            _buildOverviewCard(
              'Monthly Active',
              '${_analytics?.monthlyActiveUsers ?? 0}',
              Icons.calendar_month,
              Colors.purple,
              '${((_analytics?.monthlyActiveUsers ?? 0) / (_analytics?.totalUsers ?? 1) * 100).toStringAsFixed(1)}% MAU',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUserMetricsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('👥 User Metrics', Icons.people_outline),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.blue.withValues(alpha: 0.2),
                Colors.blue.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              _buildMetricRow('Total Users', '${_analytics?.totalUsers ?? 0}',
                  Icons.people),
              _buildMetricRow(
                  'New Users Today',
                  '+${_analytics?.newUsersToday ?? 0}',
                  Icons.person_add,
                  Colors.green),
              _buildMetricRow(
                  'New Users This Week',
                  '+${_analytics?.newUsersThisWeek ?? 0}',
                  Icons.trending_up,
                  Colors.cyan),
              _buildMetricRow(
                  'Verified Creators',
                  '${_analytics?.verifiedCreators ?? 0}',
                  Icons.verified,
                  Colors.amber),
              _buildMetricRow('Blocked Users',
                  '${_analytics?.blockedUsers ?? 0}', Icons.block, Colors.red),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContentMetricsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('📚 Content Metrics', Icons.library_books),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildContentCard('Notes', '${_analytics?.totalNotes ?? 0}',
                Icons.note, Colors.orange),
            const SizedBox(width: 12),
            _buildContentCard(
                'Flashcards',
                '${_analytics?.totalFlashcards ?? 0}',
                Icons.style,
                Colors.green),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildContentCard('Quizzes', '${_analytics?.totalQuizzes ?? 0}',
                Icons.quiz, Colors.purple),
            const SizedBox(width: 12),
            _buildContentCard('Podcasts', '${_analytics?.totalPodcasts ?? 0}',
                Icons.podcasts, Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _buildBattleMetricsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
            '⚔️ Battle & Tournament Metrics', Icons.sports_esports),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.cyan.withValues(alpha: 0.2),
                Colors.cyan.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.cyan.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildBattleStat('Total Battles',
                        '${_battleStats?.totalBattles ?? 0}', Colors.cyan),
                  ),
                  Expanded(
                    child: _buildBattleStat('Active Now',
                        '${_battleStats?.activeBattles ?? 0}', Colors.green),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildBattleStat('Completed Today',
                        '${_battleStats?.completedToday ?? 0}', Colors.amber),
                  ),
                  Expanded(
                    child: _buildBattleStat(
                        'This Week',
                        '${_battleStats?.completedThisWeek ?? 0}',
                        Colors.orange),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildBattleStat(
                        'Avg Duration',
                        '${_battleStats?.avgDurationMinutes.toStringAsFixed(1)}m',
                        Colors.purple),
                  ),
                  Expanded(
                    child: _buildBattleStat(
                        'Tournaments',
                        '${_battleStats?.totalTournaments ?? 0}',
                        Colors.deepOrange),
                  ),
                ],
              ),
              if ((_battleStats?.activeTournaments ?? 0) > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.military_tech, color: Colors.amber, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${_battleStats?.activeTournaments} Active Tournament(s)',
                        style: const TextStyle(
                            color: Colors.amber, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMarketplaceSection() {
    final marketplace = _marketplaceAnalytics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('🛒 Marketplace Analytics', Icons.store),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.green.withValues(alpha: 0.2),
                Colors.green.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              // Revenue Overview
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Total Revenue',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.monetization_on,
                            color: Colors.amber, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          '${NumberFormat.compact().format(marketplace?.totalRevenueLP ?? 0)} LP',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildMarketplaceStat('Today',
                        '${marketplace?.revenueToday ?? 0} LP', Colors.green),
                  ),
                  Expanded(
                    child: _buildMarketplaceStat('This Week',
                        '${marketplace?.revenueThisWeek ?? 0} LP', Colors.teal),
                  ),
                  Expanded(
                    child: _buildMarketplaceStat(
                        'This Month',
                        '${marketplace?.revenueThisMonth ?? 0} LP',
                        Colors.cyan),
                  ),
                ],
              ),
              const Divider(color: Colors.white24, height: 32),
              // Listings & Transactions
              _buildMetricRow('Total Listings',
                  '${marketplace?.totalListings ?? 0}', Icons.inventory),
              _buildMetricRow(
                  'Pending Approval',
                  '${marketplace?.pendingApproval ?? 0}',
                  Icons.hourglass_empty,
                  Colors.orange),
              _buildMetricRow('Total Transactions',
                  '${marketplace?.totalTransactions ?? 0}', Icons.receipt_long),
              _buildMetricRow(
                  'Transactions Today',
                  '+${marketplace?.transactionsToday ?? 0}',
                  Icons.trending_up,
                  Colors.green),
            ],
          ),
        ),
        // Top Selling Items
        if (marketplace?.topSellingItems.isNotEmpty ?? false) ...[
          const SizedBox(height: 16),
          const Text(
            '🏆 Top Selling Items',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...marketplace!.topSellingItems
              .map((item) => _buildTopSellingItemCard(item)),
        ],
      ],
    );
  }

  Widget _buildGroupsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('👥 Study Groups', Icons.groups),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.withValues(alpha: 0.2),
                Colors.purple.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildGroupStat('Total Groups',
                        '${_groupStats?.totalGroups ?? 0}', Colors.purple),
                  ),
                  Expanded(
                    child: _buildGroupStat('Active (7d)',
                        '${_groupStats?.activeGroups ?? 0}', Colors.green),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildGroupStat('New Today',
                        '+${_groupStats?.newGroupsToday ?? 0}', Colors.cyan),
                  ),
                  Expanded(
                    child: _buildGroupStat(
                        'Total Messages',
                        NumberFormat.compact()
                            .format(_groupStats?.totalMessages ?? 0),
                        Colors.orange),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Top Groups
        if (_groupStats?.topGroups.isNotEmpty ?? false) ...[
          const SizedBox(height: 16),
          const Text(
            '🏆 Most Active Groups',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._groupStats!.topGroups.map((group) => _buildTopGroupCard(group)),
        ],
      ],
    );
  }

  Widget _buildTopCreatorsSection() {
    if (_topCreators.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('⭐ Top Verified Creators', Icons.star),
        const SizedBox(height: 12),
        ..._topCreators.map((creator) => _buildTopCreatorCard(creator)),
      ],
    );
  }

  // ============================================================================
  // HELPER WIDGETS
  // ============================================================================

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCard(
      String title, String value, IconData icon, Color color, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    subtitle,
                    style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, IconData icon,
      [Color color = Colors.white]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color.withValues(alpha: 0.7), size: 20),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white70)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMarketplaceStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTopSellingItemCard(TopSellingItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.note, color: Colors.green, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'by ${item.creatorName}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.sales} sales',
                style: const TextStyle(
                    color: Colors.green, fontWeight: FontWeight.bold),
              ),
              Text(
                '${item.price} LP',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopGroupCard(TopGroup group) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.purple.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.group, color: Colors.purple, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        group.name,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (group.isActive) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'ACTIVE',
                          style: TextStyle(
                              color: Colors.green,
                              fontSize: 9,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${group.memberCount} members',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                NumberFormat.compact().format(group.messageCount),
                style: const TextStyle(
                    color: Colors.purple, fontWeight: FontWeight.bold),
              ),
              const Text(
                'messages',
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopCreatorCard(TopCreator creator) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.amber.withValues(alpha: 0.2),
            Colors.amber.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: creator.avatarUrl != null
                ? NetworkImage(creator.avatarUrl!)
                : null,
            child: creator.avatarUrl == null
                ? Text(
                    creator.displayName.isNotEmpty
                        ? creator.displayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      creator.displayName,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    if (creator.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified,
                          color: Color(0xFF3897F0), size: 16),
                    ],
                  ],
                ),
                Text(
                  '${creator.noteCount} notes • ⭐ ${creator.avgRating.toStringAsFixed(1)}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${creator.totalSales}',
                style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 18),
              ),
              const Text(
                'sales',
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
