import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/ceat/motivation_profile_service.dart';
import '../../models/ceat/motivation_profile.dart';
import '../../providers/user_provider.dart';
import '../../widgets/ui/skeleton_loaders.dart';
import '../../utils/animation_utils.dart';

/// Motivation Profile Screen
/// Displays learner's motivation type, engagement metrics, and personalized recommendations
/// Implements CEAT (Cognitive, Emotional, Adaptive, Teaching) motivation component
class MotivationProfileScreen extends StatefulWidget {
  const MotivationProfileScreen({Key? key}) : super(key: key);

  @override
  State<MotivationProfileScreen> createState() =>
      _MotivationProfileScreenState();
}

class _MotivationProfileScreenState extends State<MotivationProfileScreen> {
  late final MotivationProfileService _motivationService;

  bool isLoading = false;
  bool isRefreshing = false;
  bool isAnalyzing = false;
  MotivationInsights? insights;

  @override
  void initState() {
    super.initState();
    _motivationService = MotivationProfileService();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      final loadedInsights =
          await _motivationService.getMotivationInsights(userId);

      if (mounted) {
        setState(() {
          insights = loadedInsights;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() => isRefreshing = true);
    await _loadData();
    setState(() => isRefreshing = false);
  }

  Future<void> _reanalyzeProfile() async {
    setState(() => isAnalyzing = true);
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      // Force fresh analysis
      await _motivationService.analyzeMotivationProfile(userId);
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile reanalyzed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error analyzing: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isAnalyzing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Motivation Profile'),
        actions: [
          IconButton(
            icon: isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: isRefreshing ? null : _refreshData,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: isLoading
          ? _buildLoadingState()
          : RefreshIndicator(
              onRefresh: _refreshData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // CEAT Info Card
                    FadeInWidget(
                      duration: FlaireDurations.medium,
                      child: _buildCEATInfoCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Motivation Type Card
                    SlideInWidget(
                      delay: const Duration(milliseconds: 100),
                      direction: SlideDirection.bottom,
                      child: _buildMotivationTypeCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Engagement Score
                    SlideInWidget(
                      delay: const Duration(milliseconds: 200),
                      direction: SlideDirection.bottom,
                      child: _buildEngagementScoreCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Preference Distribution
                    SlideInWidget(
                      delay: const Duration(milliseconds: 300),
                      direction: SlideDirection.bottom,
                      child: _buildPreferenceChart(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Encouragement Style
                    SlideInWidget(
                      delay: const Duration(milliseconds: 400),
                      direction: SlideDirection.bottom,
                      child: _buildEncouragementStyleCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Recommendations
                    SlideInWidget(
                      delay: const Duration(milliseconds: 500),
                      direction: SlideDirection.bottom,
                      child: _buildRecommendationsCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Stats Card
                    SlideInWidget(
                      delay: const Duration(milliseconds: 600),
                      direction: SlideDirection.bottom,
                      child: _buildStatsCard(primaryColor),
                    ),
                    const SizedBox(height: 24),

                    // Reanalyze Button
                    _buildReanalyzeButton(primaryColor),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SkeletonCard(height: 150),
          const SizedBox(height: 16),
          const SkeletonCard(height: 120),
          const SizedBox(height: 16),
          const SkeletonCard(height: 200),
          const SizedBox(height: 16),
          const SkeletonCard(height: 180),
        ],
      ),
    );
  }

  Widget _buildCEATInfoCard(Color primaryColor) {
    return Card(
      color: primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CEAT Motivation System',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Personalized encouragement tailored to your learning style',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMotivationTypeCard(Color primaryColor) {
    final profile = insights?.profile ?? MotivationProfile.defaultProfile('');
    final typeInfo = _getMotivationTypeInfo(profile.primaryMotivation);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Type Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: typeInfo.color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                typeInfo.icon,
                color: typeInfo.color,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),

            // Type Name
            Text(
              typeInfo.name,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: typeInfo.color,
              ),
            ),
            const SizedBox(height: 8),

            // Type Description
            Text(
              typeInfo.description,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Motivation Boost Status
            if (insights?.needsBoost == true)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.battery_charging_full,
                        color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Motivation boost recommended',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEngagementScoreCard(Color primaryColor) {
    final score = insights?.engagementScore ?? 50;
    final level = insights?.engagementLevel ?? 'Moderate';
    final color = _getEngagementColor(score);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Engagement Score',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    level,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Circular Progress
            Center(
              child: SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 12,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${score.toInt()}',
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          'out of 100',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _getEngagementDescription(score),
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferenceChart(Color primaryColor) {
    final profile = insights?.profile ?? MotivationProfile.defaultProfile('');
    final preferences = profile.preferences;

    if (preferences.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Learning Preferences',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: RadarChart(
                RadarChartData(
                  radarShape: RadarShape.polygon,
                  radarBorderData: BorderSide(color: Colors.grey[300]!),
                  gridBorderData: BorderSide(color: Colors.grey[200]!),
                  titleTextStyle: const TextStyle(fontSize: 11),
                  ticksTextStyle: const TextStyle(fontSize: 8),
                  tickCount: 4,
                  tickBorderData: BorderSide(color: Colors.grey[300]!),
                  getTitle: (index, angle) {
                    final labels = [
                      'Achievement',
                      'Competition',
                      'Mastery',
                      'Social',
                      'Progress'
                    ];
                    if (index < labels.length) {
                      return RadarChartTitle(text: labels[index]);
                    }
                    return const RadarChartTitle(text: '');
                  },
                  dataSets: [
                    RadarDataSet(
                      fillColor: primaryColor.withValues(alpha: 0.2),
                      borderColor: primaryColor,
                      borderWidth: 2,
                      entryRadius: 4,
                      dataEntries: [
                        RadarEntry(
                            value: (preferences['achievement'] ?? 0) * 100),
                        RadarEntry(
                            value: (preferences['competition'] ?? 0) * 100),
                        RadarEntry(value: (preferences['mastery'] ?? 0) * 100),
                        RadarEntry(value: (preferences['social'] ?? 0) * 100),
                        RadarEntry(value: (preferences['progress'] ?? 0) * 100),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEncouragementStyleCard(Color primaryColor) {
    final profile = insights?.profile ?? MotivationProfile.defaultProfile('');
    final style = profile.encouragementStyle;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Encouragement Style',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Style Features
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (style.rewardMentions)
                  _buildStyleChip(
                      Icons.star, 'Achievement Focused', Colors.amber),
                if (style.comparisons)
                  _buildStyleChip(
                      Icons.leaderboard, 'Competitive', Colors.blue),
                if (style.focusOnGrowth)
                  _buildStyleChip(
                      Icons.trending_up, 'Growth Oriented', Colors.green),
                if (style.socialElements)
                  _buildStyleChip(
                      Icons.group, 'Social Motivated', Colors.purple),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),

            // Sample Encouragement
            const Text(
              'Sample Encouragement',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.format_quote, color: primaryColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      profile.getRandomPhrase(),
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyleChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard(Color primaryColor) {
    final recommendations = insights?.recommendations ?? [];

    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'Personalized Recommendations',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...recommendations.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(Color primaryColor) {
    final profile = insights?.profile ?? MotivationProfile.defaultProfile('');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Activity Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total Sessions',
                    profile.totalSessions.toString(),
                    Icons.school,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Achievements',
                    profile.totalAchievements.toString(),
                    Icons.emoji_events,
                    Colors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Battles',
                    profile.totalBattles.toString(),
                    Icons.sports_esports,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Avg. Session',
                    '${profile.averageSessionDuration.toStringAsFixed(0)} min',
                    Icons.timer,
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReanalyzeButton(Color primaryColor) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: isAnalyzing ? null : _reanalyzeProfile,
        icon: isAnalyzing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_fix_high),
        label: Text(isAnalyzing ? 'Analyzing...' : 'Reanalyze My Profile'),
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: BorderSide(color: primaryColor),
        ),
      ),
    );
  }

  // Helper Methods
  _MotivationTypeInfo _getMotivationTypeInfo(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return _MotivationTypeInfo(
          name: 'The Achiever',
          description:
              'You\'re motivated by badges, rewards, and unlocking achievements. '
              'You love collecting accomplishments and celebrating milestones!',
          icon: Icons.emoji_events,
          color: Colors.amber,
        );
      case MotivationType.competitor:
        return _MotivationTypeInfo(
          name: 'The Competitor',
          description:
              'You thrive on competition and comparison. Leaderboards and battles '
              'fuel your drive to be the best and outperform others!',
          icon: Icons.leaderboard,
          color: Colors.red,
        );
      case MotivationType.mastery:
        return _MotivationTypeInfo(
          name: 'The Scholar',
          description:
              'Deep understanding is your goal. You prefer thorough learning over '
              'quick wins and value truly mastering each concept.',
          icon: Icons.school,
          color: Colors.blue,
        );
      case MotivationType.social:
        return _MotivationTypeInfo(
          name: 'The Social Learner',
          description:
              'You learn best with others! Group activities, sharing knowledge, '
              'and collaborative learning keep you engaged.',
          icon: Icons.group,
          color: Colors.purple,
        );
      case MotivationType.progressDriven:
        return _MotivationTypeInfo(
          name: 'The Tracker',
          description:
              'Visual progress keeps you motivated. You love seeing completion '
              'percentages, checkpoints, and tracking your journey.',
          icon: Icons.trending_up,
          color: Colors.green,
        );
      case MotivationType.balanced:
        return _MotivationTypeInfo(
          name: 'The Explorer',
          description:
              'You have a balanced approach to learning! You appreciate variety '
              'and adapt well to different motivation styles.',
          icon: Icons.explore,
          color: Colors.teal,
        );
    }
  }

  Color _getEngagementColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.blue;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  String _getEngagementDescription(double score) {
    if (score >= 80) {
      return 'Excellent engagement! You\'re highly motivated and consistent with your studies.';
    }
    if (score >= 60) {
      return 'Good engagement! Keep up the momentum and stay consistent.';
    }
    if (score >= 40) {
      return 'Moderate engagement. Try setting smaller goals to boost motivation.';
    }
    return 'Let\'s work on boosting your engagement! Small steps lead to big progress.';
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Motivation Profile Help'),
        content: const SingleChildScrollView(
          child: Text(
            'Your Motivation Profile is built from your learning behavior:\n\n'
            '• Motivation Type: Your dominant learning motivation style\n'
            '• Engagement Score: How consistently you study (0-100)\n'
            '• Preferences: Your strengths across different motivation areas\n'
            '• Encouragement Style: How FLAIRE personalizes feedback for you\n\n'
            'The system adapts to your style to keep you motivated!',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

/// Helper class for motivation type display info
class _MotivationTypeInfo {
  final String name;
  final String description;
  final IconData icon;
  final Color color;

  const _MotivationTypeInfo({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
  });
}
