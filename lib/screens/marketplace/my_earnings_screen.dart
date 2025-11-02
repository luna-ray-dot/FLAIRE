import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../models/marketplace/marketplace_note.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

/// My Earnings Screen
/// Dashboard for creators to view earnings and published notes
class MyEarningsScreen extends StatefulWidget {
  const MyEarningsScreen({Key? key}) : super(key: key);

  @override
  State<MyEarningsScreen> createState() => _MyEarningsScreenState();
}

class _MyEarningsScreenState extends State<MyEarningsScreen> {
  bool _isLoading = true;
  List<MarketplaceNote> _publishedNotes = [];
  Map<String, dynamic> _earningsData = {};
  int _totalEarnings = 0;
  int _totalUnlocks = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final userId = Provider.of<String?>(context, listen: false);
      if (userId == null) return;

      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);

      // Load published notes
      _publishedNotes = await marketplaceService.getMyNotes(userId);

      // Load earnings data
      _earningsData = await marketplaceService.getCreatorEarnings(userId);

      // Calculate totals
      _totalEarnings = _earningsData['totalEarnings'] ?? 0;
      _totalUnlocks = _earningsData['totalUnlocks'] ?? 0;

      setState(() => _isLoading = false);
    } catch (e) {
      Logger.error('Error loading earnings: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('My Earnings'),
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withValues(alpha: 0.3),
                  Theme.of(context).scaffoldBackgroundColor
                ],
              ),
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: const SizedBox(height: 20)),
                        SliverToBoxAdapter(child: _buildEarningsSummary()),
                        SliverToBoxAdapter(child: const SizedBox(height: 24)),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'Published Notes (${_publishedNotes.length})',
                              style: TextStyle(
                                  color: context.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: const SizedBox(height: 12)),
                        _publishedNotes.isEmpty
                            ? SliverToBoxAdapter(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40),
                                    child: Column(
                                      children: [
                                        Icon(Icons.notes,
                                            size: 80,
                                            color: context.iconSecondary),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No published notes yet',
                                          style: TextStyle(
                                              color: context.textSecondary
                                                  .withValues(alpha: 0.6),
                                              fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) =>
                                      _buildNoteCard(_publishedNotes[index]),
                                  childCount: _publishedNotes.length,
                                ),
                              ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsSummary() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  context.warningColor.withValues(alpha: 0.2),
                  context.warningColor.withValues(alpha: 0.1)
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: context.warningColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.account_balance_wallet,
                        color: context.warningColor, size: 32),
                    const SizedBox(width: 12),
                    Text('Total Earnings',
                        style: TextStyle(
                            color: context.textSecondary, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.stars, color: context.warningColor, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      '$_totalEarnings LP',
                      style: TextStyle(
                          color: context.warningColor,
                          fontSize: 36,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                          'Notes',
                          '${_publishedNotes.length}',
                          Icons.description,
                          context.infoColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard('Unlocks', '$_totalUnlocks',
                          Icons.lock_open, AppTheme.successColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: context.textSecondary.withValues(alpha: 0.6),
                  fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildNoteCard(MarketplaceNote note) {
    final earnings = note.totalRevenue;
    final unlocks = note.unlockCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            _getStatusColor(note.status).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _getStatusColor(note.status)
                                .withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        note.status.toString().split('.').last.toUpperCase(),
                        style: TextStyle(
                            color: _getStatusColor(note.status),
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.stars,
                            color: context.warningColor, size: 16),
                        const SizedBox(width: 4),
                        Text('$earnings LP',
                            style: TextStyle(
                                color: context.warningColor,
                                fontSize: 14,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(note.title,
                    style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.lock_open_outlined,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text('$unlocks unlocks',
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                    const SizedBox(width: 16),
                    Icon(Icons.star,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text(note.avgRating.toStringAsFixed(1),
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                    const SizedBox(width: 16),
                    Icon(Icons.attach_money,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text('${note.priceLP} LP',
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(MarketplaceNoteStatus status) {
    switch (status) {
      case MarketplaceNoteStatus.published:
        return AppTheme.successColor;
      case MarketplaceNoteStatus.pending:
        return context.warningColor;
      case MarketplaceNoteStatus.removed:
        return AppTheme.errorColor;
      default:
        return context.dividerColor;
    }
  }
}
