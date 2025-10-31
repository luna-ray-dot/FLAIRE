import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../services/ceat/motivation_profile_service.dart';
import '../../models/ceat/motivation_profile.dart';

/// Motivation Profile Screen
///
/// Displays learner's motivation profile with:
/// - Primary motivation type
/// - Preference radar chart
/// - Reward preferences
/// - Engagement metrics
/// - Personalized recommendations
class MotivationProfileScreen extends StatefulWidget {
  const MotivationProfileScreen({super.key});

  @override
  State<MotivationProfileScreen> createState() =>
      _MotivationProfileScreenState();
}

class _MotivationProfileScreenState extends State<MotivationProfileScreen> {
  final MotivationProfileService _motivationService =
      MotivationProfileService();

  bool _isLoading = true;
  bool _isAnalyzing = false;
  MotivationProfile? _profile;
  double _engagementScore = 0;
  List<String> _recommendations = [];

  @override
  void initState() {
    super.initState();
    // Defer loading to avoid issues with provider context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMotivationProfile();
    });
  }

  Future<void> _loadMotivationProfile() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      final insights = await _motivationService.getMotivationInsights(userId);

      setState(() {
        _profile = insights.profile;
        _engagementScore = insights.engagementScore;
        _recommendations = insights.recommendations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading motivation profile: $e')),
        );
      }
    }
  }

  Future<void> _analyzeProfile() async {
    setState(() => _isAnalyzing = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      final profile = await _motivationService.analyzeMotivationProfile(userId);

      setState(() {
        _profile = profile;
        _isAnalyzing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated with latest behavioral data!'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Reload insights
      await _loadMotivationProfile();
    } catch (e) {
      setState(() => _isAnalyzing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error analyzing profile: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Motivation Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMotivationProfile,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelpDialog,
            tooltip: 'Help',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profile == null
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadMotivationProfile,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profile Header
                        _buildProfileHeader(),

                        const SizedBox(height: 24),

                        // Engagement Score
                        _buildEngagementScore(),

                        const SizedBox(height: 24),

                        // Motivation Type Card
                        _buildMotivationTypeCard(),

                        const SizedBox(height: 24),

                        // Preferences Radar Chart
                        _buildPreferencesRadarChart(),

                        const SizedBox(height: 24),

                        // Behavioral Metrics
                        _buildBehavioralMetrics(),

                        const SizedBox(height: 24),

                        // Reward Preferences
                        _buildRewardPreferences(),

                        const SizedBox(height: 24),

                        // Recommendations
                        _buildRecommendations(),

                        const SizedBox(height: 24),

                        // Analyze Profile Button
                        _buildAnalyzeButton(),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Motivation Profile Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start studying to build your profile',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade500,
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _analyzeProfile,
            icon: _isAnalyzing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.analytics),
            label: Text(_isAnalyzing ? 'Analyzing...' : 'Analyze Profile'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final daysOld = DateTime.now().difference(_profile!.lastUpdated).inDays;
    final needsUpdate = _profile!.needsUpdate;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple.shade400, Colors.purple.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.psychology,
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
                    'Your Motivation Profile',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.update,
                        size: 14,
                        color: needsUpdate ? Colors.orange : Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        daysOld == 0
                            ? 'Updated today'
                            : 'Updated $daysOld day${daysOld == 1 ? "" : "s"} ago',
                        style: TextStyle(
                          fontSize: 12,
                          color: needsUpdate ? Colors.orange : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  if (needsUpdate)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Consider re-analyzing for latest insights',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange.shade700,
                          fontStyle: FontStyle.italic,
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

  Widget _buildEngagementScore() {
    Color scoreColor;
    String scoreLabel;
    IconData scoreIcon;

    if (_engagementScore >= 80) {
      scoreColor = Colors.green;
      scoreLabel = 'Excellent';
      scoreIcon = Icons.trending_up;
    } else if (_engagementScore >= 60) {
      scoreColor = Colors.blue;
      scoreLabel = 'Good';
      scoreIcon = Icons.trending_up;
    } else if (_engagementScore >= 40) {
      scoreColor = Colors.orange;
      scoreLabel = 'Moderate';
      scoreIcon = Icons.trending_flat;
    } else {
      scoreColor = Colors.red;
      scoreLabel = 'Needs Boost';
      scoreIcon = Icons.trending_down;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.speed,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Engagement Score',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CircularProgressIndicator(
                    value: _engagementScore / 100,
                    strokeWidth: 12,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_engagementScore.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    Text(
                      scoreLabel,
                      style: TextStyle(
                        fontSize: 16,
                        color: scoreColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(scoreIcon, color: scoreColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  _getEngagementMessage(),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getEngagementMessage() {
    if (_engagementScore >= 80) {
      return 'Outstanding engagement! Keep it up!';
    } else if (_engagementScore >= 60) {
      return 'Great progress! You\'re doing well!';
    } else if (_engagementScore >= 40) {
      return 'Good effort! Try to stay consistent!';
    } else {
      return 'Let\'s boost your motivation together!';
    }
  }

  Widget _buildMotivationTypeCard() {
    final type = _profile!.primaryMotivation;
    final typeInfo = _getMotivationTypeInfo(type);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Primary Motivation Type',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: typeInfo['colors'] as List<Color>,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    typeInfo['icon'] as IconData,
                    color: Colors.white,
                    size: 40,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          typeInfo['name'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          typeInfo['description'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.lightbulb_outline,
              'Best For',
              typeInfo['bestFor'] as String,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.stars,
              'Strengths',
              typeInfo['strengths'] as String,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }

  Map<String, dynamic> _getMotivationTypeInfo(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return {
          'name': 'Achiever',
          'icon': Icons.emoji_events,
          'colors': [Colors.amber.shade400, Colors.amber.shade700],
          'description': 'Driven by badges and accomplishments',
          'bestFor': 'Completing challenges and earning rewards',
          'strengths': 'Goal-oriented, consistent, milestone-driven',
        };
      case MotivationType.competitor:
        return {
          'name': 'Competitor',
          'icon': Icons.military_tech,
          'colors': [Colors.red.shade400, Colors.red.shade700],
          'description': 'Motivated by rankings and challenges',
          'bestFor': 'Battles, leaderboards, and competitions',
          'strengths':
              'Energetic, driven by comparison, thrives under pressure',
        };
      case MotivationType.mastery:
        return {
          'name': 'Master',
          'icon': Icons.school,
          'colors': [Colors.indigo.shade400, Colors.indigo.shade700],
          'description': 'Focused on deep understanding',
          'bestFor': 'In-depth study and concept mastery',
          'strengths': 'Patient, thorough, seeks comprehension',
        };
      case MotivationType.social:
        return {
          'name': 'Social Learner',
          'icon': Icons.people,
          'colors': [Colors.green.shade400, Colors.green.shade700],
          'description': 'Motivated by peer interaction',
          'bestFor': 'Group study and collaborative learning',
          'strengths': 'Communicative, supportive, team-oriented',
        };
      case MotivationType.progressDriven:
        return {
          'name': 'Progress Tracker',
          'icon': Icons.timeline,
          'colors': [Colors.blue.shade400, Colors.blue.shade700],
          'description': 'Motivated by visible progress',
          'bestFor': 'Structured learning paths and checkpoints',
          'strengths': 'Organized, methodical, tracking-focused',
        };
      case MotivationType.balanced:
        return {
          'name': 'Balanced',
          'icon': Icons.balance,
          'colors': [Colors.purple.shade400, Colors.purple.shade700],
          'description': 'Mix of all motivation types',
          'bestFor': 'Variety and flexible approaches',
          'strengths': 'Adaptable, well-rounded, versatile',
        };
    }
  }

  Widget _buildPreferencesRadarChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.radar,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Motivation Preferences',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: RadarChart(
                RadarChartData(
                  radarShape: RadarShape.polygon,
                  tickCount: 5,
                  ticksTextStyle: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 10,
                  ),
                  radarBorderData: BorderSide(
                    color: Colors.grey.shade300,
                    width: 2,
                  ),
                  gridBorderData: BorderSide(
                    color: Colors.grey.shade200,
                    width: 1,
                  ),
                  tickBorderData: BorderSide(
                    color: Colors.grey.shade300,
                    width: 1,
                  ),
                  getTitle: (index, angle) {
                    final titles = [
                      'Achievement',
                      'Competition',
                      'Mastery',
                      'Social',
                      'Progress'
                    ];
                    return RadarChartTitle(
                      text: titles[index],
                      angle: angle,
                    );
                  },
                  dataSets: [
                    RadarDataSet(
                      fillColor: Colors.purple.withValues(alpha: 0.3),
                      borderColor: Colors.purple,
                      borderWidth: 2,
                      entryRadius: 3,
                      dataEntries: [
                        RadarEntry(
                            value:
                                (_profile!.preferences['achievement'] ?? 0.5) *
                                    100),
                        RadarEntry(
                            value:
                                (_profile!.preferences['competition'] ?? 0.5) *
                                    100),
                        RadarEntry(
                            value: (_profile!.preferences['mastery'] ?? 0.5) *
                                100),
                        RadarEntry(
                            value:
                                (_profile!.preferences['social'] ?? 0.5) * 100),
                        RadarEntry(
                            value: (_profile!.preferences['progress'] ?? 0.5) *
                                100),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Your unique motivation fingerprint',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBehavioralMetrics() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.insights,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Behavioral Metrics',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    label: 'Study Sessions',
                    value: '${_profile!.totalSessions}',
                    icon: Icons.play_circle_outline,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    label: 'Achievements',
                    value: '${_profile!.totalAchievements}',
                    icon: Icons.emoji_events,
                    color: Colors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    label: 'Battles',
                    value: '${_profile!.totalBattles}',
                    icon: Icons.sports_esports,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    label: 'Avg Session',
                    value:
                        '${_profile!.averageSessionDuration.toStringAsFixed(0)}m',
                    icon: Icons.timer,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRewardPreferences() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.card_giftcard,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Preferred Rewards',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _profile!.rewardPreferences.map((reward) {
                final rewardInfo = _getRewardInfo(reward);
                return Chip(
                  avatar: Icon(
                    rewardInfo['icon'] as IconData,
                    size: 18,
                    color: rewardInfo['color'] as Color,
                  ),
                  label: Text(rewardInfo['name'] as String),
                  backgroundColor:
                      (rewardInfo['color'] as Color).withValues(alpha: 0.1),
                  side: BorderSide(
                    color:
                        (rewardInfo['color'] as Color).withValues(alpha: 0.3),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _getRewardInfo(RewardType type) {
    switch (type) {
      case RewardType.badges:
        return {
          'name': 'Badges',
          'icon': Icons.shield,
          'color': Colors.amber,
        };
      case RewardType.points:
        return {
          'name': 'Points',
          'icon': Icons.stars,
          'color': Colors.orange,
        };
      case RewardType.leaderboard:
        return {
          'name': 'Leaderboard',
          'icon': Icons.leaderboard,
          'color': Colors.red,
        };
      case RewardType.progressBar:
        return {
          'name': 'Progress Bars',
          'icon': Icons.linear_scale,
          'color': Colors.blue,
        };
      case RewardType.certificates:
        return {
          'name': 'Certificates',
          'icon': Icons.workspace_premium,
          'color': Colors.purple,
        };
      case RewardType.unlockableContent:
        return {
          'name': 'Unlockables',
          'icon': Icons.lock_open,
          'color': Colors.green,
        };
      case RewardType.socialRecognition:
        return {
          'name': 'Social Recognition',
          'icon': Icons.people_alt,
          'color': Colors.teal,
        };
    }
  }

  Widget _buildRecommendations() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.recommend,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Personalized Recommendations',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._recommendations.map((recommendation) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lightbulb,
                        size: 16,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        recommendation,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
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

  Widget _buildAnalyzeButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isAnalyzing ? null : _analyzeProfile,
        icon: _isAnalyzing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.analytics),
        label: Text(
          _isAnalyzing ? 'Analyzing Behavior...' : 'Re-Analyze Profile',
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Motivation Profile Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'What is a Motivation Profile?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your motivation profile is built by analyzing your learning '
                'behavior - what drives you, what rewards you prefer, and how '
                'you engage with content.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Motivation Types:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildHelpItem('Achiever', 'Loves badges and milestones'),
              _buildHelpItem('Competitor', 'Thrives on rankings and battles'),
              _buildHelpItem('Master', 'Seeks deep understanding'),
              _buildHelpItem('Social', 'Motivated by peer interaction'),
              _buildHelpItem('Progress Tracker', 'Driven by visible progress'),
              _buildHelpItem('Balanced', 'Mix of all types'),
              const SizedBox(height: 16),
              const Text(
                'Re-Analysis:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Re-analyze your profile weekly to capture changes in your '
                'learning behavior and get updated recommendations.',
              ),
            ],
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

  Widget _buildHelpItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.bodyMedium,
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
