import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/battle_statistics.dart';
import '../services/battle_statistics_service.dart';
import '../services/study_data_export_service.dart';
import '../widgets/stats/stat_card.dart';
import '../widgets/stats/performance_chart.dart';
import '../widgets/stats/battle_history_card.dart';
import 'battle_replay_screen.dart';
import '../l10n/app_localizations.dart';
import '../widgets/battle/elo_rating_badge.dart';

/// Battle statistics dashboard with 4 tabs
class BattleStatisticsScreen extends StatefulWidget {
  const BattleStatisticsScreen({super.key});

  @override
  State<BattleStatisticsScreen> createState() => _BattleStatisticsScreenState();
}

class _BattleStatisticsScreenState extends State<BattleStatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final BattleStatisticsService _service = BattleStatisticsService();
  final ScreenshotController _screenshotController = ScreenshotController();

  // Data
  BattleStatistics? _stats;
  List<BattleHistoryItem> _history = [];
  List<SubjectStatistics> _subjectStats = [];
  List<PerformanceTrend> _trends = [];
  List<BattleAchievement> _achievements = [];

  // State
  bool _isLoading = true;
  String? _error;

  // Filters
  String? _selectedSubject;
  BattleResult? _selectedResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        final l10n = AppLocalizations.of(context);
        setState(() {
          _error = l10n?.pleaseSignInToViewStatistics ??
              'Please sign in to view statistics';
          _isLoading = false;
        });
        return;
      }

      final userId = user.uid;

      // Load all data in parallel
      final results = await Future.wait([
        _service.getBattleStatistics(userId),
        _service.getBattleHistory(userId, limit: 20),
        _service.getSubjectStatistics(userId),
        _service.getPerformanceTrends(userId, days: 30),
        _service.getAchievements(userId),
      ]);

      setState(() {
        _stats = results[0] as BattleStatistics;
        _history = results[1] as List<BattleHistoryItem>;
        _subjectStats = results[2] as List<SubjectStatistics>;
        _trends = results[3] as List<PerformanceTrend>;
        _achievements = results[4] as List<BattleAchievement>;
        _isLoading = false;
      });
    } catch (e) {
      final l10n = AppLocalizations.of(context);
      setState(() {
        _error =
            '${l10n?.failedToLoadStatistics ?? 'Failed to load statistics'}: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.battleStatistics ?? 'Battle Statistics'),
        actions: [
          if (!_isLoading && _error == null) ...[
            IconButton(
              icon: const Icon(Icons.file_download),
              onPressed: _exportToCSV,
              tooltip: 'Export to CSV',
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareStatistics,
              tooltip: l10n?.shareStatistics ?? 'Share Statistics',
            ),
          ],
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
                icon: const Icon(Icons.dashboard),
                text: l10n?.overview ?? 'Overview'),
            Tab(
                icon: const Icon(Icons.trending_up),
                text: l10n?.trends ?? 'Trends'),
            Tab(
                icon: const Icon(Icons.history),
                text: l10n?.history ?? 'History'),
            Tab(
                icon: const Icon(Icons.emoji_events),
                text: l10n?.achievements ?? 'Achievements'),
          ],
        ),
      ),
      body: Screenshot(
        controller: _screenshotController,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError(l10n)
                : RefreshIndicator(
                    onRefresh: _refreshData,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildOverviewTab(),
                        _buildTrendsTab(),
                        _buildHistoryTab(),
                        _buildAchievementsTab(),
                      ],
                    ),
                  ),
      ),
    );
  }

  /// Overview tab with summary statistics
  Widget _buildOverviewTab() {
    final l10n = AppLocalizations.of(context);
    if (_stats == null) {
      return Center(child: Text(l10n?.noDataAvailable ?? 'No data available'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // === NEW: ELO Rating Badge (A+ FEATURE) ===
        const EloRatingBadge(),
        const SizedBox(height: 24),

        // Tier badge
        Center(
          child: TierBadge(
            tier: _stats!.performanceTier,
            rating: _stats!.performanceRating,
          ),
        ),
        const SizedBox(height: 24),

        // Stats grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.3,
          children: [
            AnimatedStatCard(
              title: l10n?.totalBattles ?? 'Total Battles',
              value: _stats!.totalBattles.toString(),
              icon: Icons.sports_esports,
              color: Colors.blue,
              delay: const Duration(milliseconds: 100),
            ),
            AnimatedStatCard(
              title: l10n?.winRate ?? 'Win Rate',
              value: '${_stats!.winRate.toStringAsFixed(1)}%',
              icon: Icons.trending_up,
              color: Colors.green,
              delay: const Duration(milliseconds: 200),
            ),
            AnimatedStatCard(
              title: l10n?.currentStreak ?? 'Current Streak',
              value: _stats!.currentStreak.toString(),
              icon: Icons.local_fire_department,
              color: Colors.orange,
              delay: const Duration(milliseconds: 300),
            ),
            AnimatedStatCard(
              title: l10n?.longestStreak ?? 'Longest Streak',
              value: _stats!.longestStreak.toString(),
              icon: Icons.military_tech,
              color: Colors.purple,
              delay: const Duration(milliseconds: 400),
            ),
            AnimatedStatCard(
              title: l10n?.avgAccuracy ?? 'Avg Accuracy',
              value: '${_stats!.averageAccuracy.toStringAsFixed(1)}%',
              icon: Icons.percent,
              color: Colors.teal,
              delay: const Duration(milliseconds: 500),
            ),
            AnimatedStatCard(
              title: l10n?.perfectGames ?? 'Perfect Games',
              value: _stats!.perfectGames.toString(),
              icon: Icons.stars,
              color: Colors.amber,
              delay: const Duration(milliseconds: 600),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Record section
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.battleRecord ?? 'Battle Record',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildRecordItem(
                      context,
                      '🏆',
                      l10n?.wins ?? 'Wins',
                      _stats!.wins.toString(),
                      Colors.green,
                    ),
                    _buildRecordItem(
                      context,
                      '😢',
                      l10n?.losses ?? 'Losses',
                      _stats!.losses.toString(),
                      Colors.red,
                    ),
                    _buildRecordItem(
                      context,
                      '🤝',
                      l10n?.draws ?? 'Draws',
                      _stats!.draws.toString(),
                      Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Subject performance
        if (_subjectStats.isNotEmpty) ...[
          Text(
            l10n?.performanceBySubject ?? 'Performance by Subject',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ..._subjectStats.map((subject) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Text(
                    subject.subjectIcon,
                    style: const TextStyle(fontSize: 32),
                  ),
                  title: Text(subject.subject),
                  subtitle: Text(
                    '${subject.totalBattles} ${l10n?.battles ?? 'battles'} • ${subject.wins}W-${subject.losses}L',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${subject.winRate.toStringAsFixed(1)}%',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: _getWinRateColor(subject.winRate),
                                ),
                      ),
                      Text(
                        'win rate',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }

  /// Trends tab with charts
  Widget _buildTrendsTab() {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Win rate chart
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.winRateTrend ?? 'Win Rate Trend',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                WinRateChart(trends: _trends, height: 200),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Accuracy chart
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.accuracyTrend ?? 'Accuracy Trend',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                AccuracyChart(trends: _trends, height: 200),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Subject comparison
        if (_subjectStats.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.subjectComparison ?? 'Subject Comparison',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SubjectComparisonChart(
                    subjects: _subjectStats,
                    height: 250,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Score distribution
        if (_history.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.scoreDistribution ?? 'Score Distribution',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ScoreDistributionChart(
                    battles: _history,
                    height: 200,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// History tab with battle list
  Widget _buildHistoryTab() {
    // Get unique subjects for filter
    final subjects = _subjectStats.map((s) => s.subject).toList();

    // Filter history
    var filteredHistory = _history;
    if (_selectedSubject != null) {
      filteredHistory =
          filteredHistory.where((b) => b.subject == _selectedSubject).toList();
    }
    if (_selectedResult != null) {
      filteredHistory =
          filteredHistory.where((b) => b.result == _selectedResult).toList();
    }

    return Column(
      children: [
        // Filters
        BattleFilterChips(
          selectedSubject: _selectedSubject,
          selectedResult: _selectedResult,
          subjects: subjects,
          onSubjectChanged: (subject) {
            setState(() => _selectedSubject = subject);
          },
          onResultChanged: (result) {
            setState(() => _selectedResult = result);
          },
        ),

        // Battle list
        Expanded(
          child: BattleHistoryList(
            battles: filteredHistory,
            isLoading: false,
            onBattleTap: (battle) {
              // Navigate to battle replay
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BattleReplayScreen(
                    battleId: battle.battleId,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Achievements tab
  Widget _buildAchievementsTab() {
    final l10n = AppLocalizations.of(context);
    if (_achievements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              l10n?.noAchievementsYet ?? 'No achievements yet',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(l10n?.playBattlesToUnlockAchievements ??
                'Play battles to unlock achievements!'),
          ],
        ),
      );
    }

    // Separate unlocked and locked achievements
    final unlocked = _achievements.where((a) => a.isUnlocked).toList();
    final locked = _achievements.where((a) => !a.isUnlocked).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Unlocked achievements
        if (unlocked.isNotEmpty) ...[
          Text(
            '${l10n?.unlocked ?? 'Unlocked'} (${unlocked.length}/${_achievements.length})',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: unlocked.length,
            itemBuilder: (context, index) {
              return _buildAchievementCard(unlocked[index],
                  unlocked: true, l10n: l10n);
            },
          ),
          const SizedBox(height: 24),
        ],

        // Locked achievements
        if (locked.isNotEmpty) ...[
          Text(
            l10n?.locked ?? 'Locked',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: locked.length,
            itemBuilder: (context, index) {
              return _buildAchievementCard(locked[index],
                  unlocked: false, l10n: l10n);
            },
          ),
        ],
      ],
    );
  }

  /// Achievement card widget
  Widget _buildAchievementCard(BattleAchievement achievement,
      {required bool unlocked, AppLocalizations? l10n}) {
    final rarityColor = _getRarityColor(achievement.rarity);

    return Card(
      elevation: unlocked ? 4 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: unlocked ? rarityColor : Colors.grey.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon
              Text(
                achievement.icon,
                style: TextStyle(
                  fontSize: 48,
                  color: unlocked ? null : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),

              // Name
              Text(
                achievement.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: unlocked ? null : Colors.grey,
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),

              // Rarity
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: rarityColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  achievement.rarity.toString().split('.').last.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: rarityColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Description
              Text(
                achievement.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: unlocked
                          ? Theme.of(context).textTheme.bodySmall?.color
                          : Colors.grey,
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // Progress
              if (!unlocked) ...[
                LinearProgressIndicator(
                  value: achievement.progressPercentage / 100,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(rarityColor),
                ),
                const SizedBox(height: 4),
                Text(
                  '${achievement.progress}/${achievement.target}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else ...[
                Text(
                  '✓ ${l10n?.unlocked ?? 'Unlocked'}',
                  style: TextStyle(
                    color: rarityColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Error widget
  Widget _buildError(AppLocalizations? l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              l10n?.error ?? 'Error',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? (l10n?.unknownError ?? 'Unknown error'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: Text(l10n?.retry ?? 'Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Record item widget
  Widget _buildRecordItem(
    BuildContext context,
    String emoji,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 32)),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  /// Share statistics with screenshot
  Future<void> _exportToCSV() async {
    if (_stats == null) return;

    try {
      final exportService = StudyDataExportService();
      final csv = await exportService.exportBattleStatistics(
        stats: _stats!,
        history: _history,
        subjectStats: _subjectStats,
        trends: _trends,
      );

      if (mounted) {
        // Show export dialog with options
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.file_download, color: Colors.blue),
                SizedBox(width: 8),
                Text('Export Battle Statistics'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your battle statistics are ready to export.'),
                const SizedBox(height: 16),
                Text(
                  'Total Battles: ${_stats!.totalBattles}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Win Rate: ${(_stats!.winRate * 100).toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Total XP: ${_stats!.totalXPEarned}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Performance: ${_stats!.performanceTier}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy to Clipboard'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (context.mounted) {
                    Navigator.pop(context, true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✅ CSV copied to clipboard'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('Share File'),
                onPressed: () async {
                  Navigator.pop(context, true);

                  // Save to temporary file and share
                  final tempDir = await getTemporaryDirectory();
                  final timestamp = DateTime.now().millisecondsSinceEpoch;
                  final filename = 'flaire_battle_stats_$timestamp.csv';
                  final file = File('${tempDir.path}/$filename');
                  await file.writeAsString(csv);

                  if (context.mounted) {
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text: 'FLAIRE Battle Statistics Export',
                    );
                  }
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareStatistics() async {
    final l10n = AppLocalizations.of(context);
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              Text(l10n?.creatingScreenshot ?? 'Creating screenshot...'),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      // Capture screenshot
      final imageBytes = await _screenshotController.capture(
        pixelRatio: 2.0, // Higher quality
      );

      if (imageBytes == null) {
        throw Exception(
            l10n?.failedToCaptureScreenshot ?? 'Failed to capture screenshot');
      }

      // Save to temporary file
      final directory = await getTemporaryDirectory();
      final imagePath =
          '${directory.path}/battle_stats_${DateTime.now().millisecondsSinceEpoch}.png';
      final imageFile = File(imagePath);
      await imageFile.writeAsBytes(imageBytes);

      // Share the image with text
      final user = FirebaseAuth.instance.currentUser;
      final userName = user?.displayName ?? 'Player';

      await Share.shareXFiles(
        [XFile(imagePath)],
        text: 'Check out my battle statistics on FLAIRE!\n\n'
            '🎮 Total Battles: ${_stats?.totalBattles ?? 0}\n'
            '🏆 Win Rate: ${_stats?.winRate.toStringAsFixed(1) ?? '0'}%\n'
            '🔥 Current Streak: ${_stats?.currentStreak ?? 0}\n'
            '⚡ Avg Accuracy: ${_stats?.averageAccuracy.toStringAsFixed(1) ?? '0'}%\n\n'
            'Join me on FLAIRE!',
        subject: '$userName\'s Battle Statistics',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.statisticsSharedSuccessfully ??
                'Statistics shared successfully!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n?.failedToShare ?? 'Failed to share'}: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Get win rate color
  Color _getWinRateColor(double winRate) {
    if (winRate >= 70) return Colors.green;
    if (winRate >= 50) return Colors.orange;
    return Colors.red;
  }

  /// Get rarity color
  Color _getRarityColor(AchievementRarity rarity) {
    switch (rarity) {
      case AchievementRarity.common:
        return Colors.grey;
      case AchievementRarity.uncommon:
        return Colors.green;
      case AchievementRarity.rare:
        return Colors.blue;
      case AchievementRarity.epic:
        return Colors.purple;
      case AchievementRarity.legendary:
        return Colors.orange;
    }
  }
}
