import 'package:flutter/material.dart';
import '../../services/analytics/ai_analytics_service.dart';
import '../../models/analytics/weak_spot_analysis.dart';
import '../../utils/logger.dart';

class AIAnalyticsDashboard extends StatefulWidget {
  const AIAnalyticsDashboard({super.key});

  @override
  State<AIAnalyticsDashboard> createState() => _AIAnalyticsDashboardState();
}

class _AIAnalyticsDashboardState extends State<AIAnalyticsDashboard>
    with SingleTickerProviderStateMixin {
  final _analyticsService = AIAnalyticsService();

  bool _isLoading = true;
  String? _error;

  List<WeakSpotAnalysis> _weakSpots = [];
  Map<String, dynamic> _studyPatterns = {};
  Map<String, dynamic> _performanceTrends = {};
  List<Map<String, dynamic>> _insights = [];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadAnalytics();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  Future<void> _loadAnalytics() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final data = await _analyticsService.getDashboardAnalytics();

      setState(() {
        _weakSpots = List<WeakSpotAnalysis>.from(data['weakSpots'] ?? []);
        _studyPatterns = data['studyPatterns'] ?? {};
        _performanceTrends = data['performanceTrends'] ?? {};
        _insights =
            List<Map<String, dynamic>>.from(data['predictiveInsights'] ?? []);
        _isLoading = false;
      });

      Logger.info('Analytics dashboard loaded successfully');
    } catch (e) {
      setState(() {
        _error = 'Failed to load analytics. Please try again.';
        _isLoading = false;
      });
      Logger.error('Error loading analytics dashboard', null, e);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadAnalytics,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(context),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: _buildErrorView(),
              )
            else
              ..._buildContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          '🧠 AI Analytics',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.secondary,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _error ?? 'An error occurred',
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadAnalytics,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context) {
    return [
      // Performance Overview
      SliverToBoxAdapter(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: _buildPerformanceOverview(context),
          ),
        ),
      ),

      // Study Patterns
      SliverToBoxAdapter(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: _buildStudyPatterns(context),
          ),
        ),
      ),

      // Weak Spots
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '🎯 Weak Spots',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
      ),

      if (_weakSpots.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                '✅ No weak spots detected!\nKeep up the great work!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => FadeTransition(
                opacity: _fadeAnimation,
                child: _buildWeakSpotCard(context, _weakSpots[index]),
              ),
              childCount: _weakSpots.length,
            ),
          ),
        ),

      // Insights
      if (_insights.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '💡 Insights',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
        ),

      if (_insights.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => FadeTransition(
                opacity: _fadeAnimation,
                child: _buildInsightCard(context, _insights[index]),
              ),
              childCount: _insights.length,
            ),
          ),
        ),

      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  Widget _buildPerformanceOverview(BuildContext context) {
    final avgScore = _performanceTrends['averageScore'] as double? ?? 0.0;
    final highScore = _performanceTrends['highestScore'] as double? ?? 0.0;
    final lowScore = _performanceTrends['lowestScore'] as double? ?? 0.0;
    final trend = _performanceTrends['trend'] as String? ?? 'stable';
    final trendPercent =
        _performanceTrends['trendPercentage'] as double? ?? 0.0;

    Color trendColor = Colors.grey;
    IconData trendIcon = Icons.trending_flat;
    if (trend == 'improving') {
      trendColor = Colors.green;
      trendIcon = Icons.trending_up;
    } else if (trend == 'declining') {
      trendColor = Colors.red;
      trendIcon = Icons.trending_down;
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📊 Performance Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn(
                  context,
                  '${avgScore.toStringAsFixed(1)}%',
                  'Average',
                  Colors.blue,
                ),
                _buildStatColumn(
                  context,
                  '${highScore.toStringAsFixed(1)}%',
                  'Highest',
                  Colors.green,
                ),
                _buildStatColumn(
                  context,
                  '${lowScore.toStringAsFixed(1)}%',
                  'Lowest',
                  Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: trendColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(trendIcon, color: trendColor),
                  const SizedBox(width: 8),
                  Text(
                    'Trend: ${trend.toUpperCase()} (${trendPercent.toStringAsFixed(1)}%)',
                    style: TextStyle(
                      color: trendColor,
                      fontWeight: FontWeight.bold,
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

  Widget _buildStatColumn(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildStudyPatterns(BuildContext context) {
    final totalHours = _studyPatterns['totalHours'] as int? ?? 0;
    final activeDays = _studyPatterns['activeDays'] as int? ?? 0;
    final avgDaily = _studyPatterns['avgDailyMinutes'] as int? ?? 0;
    final peakHour =
        _studyPatterns['peakStudyHourFormatted'] as String? ?? 'N/A';
    final mostStudied =
        _studyPatterns['mostStudiedSubject'] as String? ?? 'None';

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📚 Study Patterns (Last 30 Days)',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            _buildPatternRow(
                Icons.schedule, 'Total Study Time', '$totalHours hours'),
            const SizedBox(height: 12),
            _buildPatternRow(
                Icons.calendar_today, 'Active Days', '$activeDays days'),
            const SizedBox(height: 12),
            _buildPatternRow(
                Icons.access_time, 'Daily Average', '$avgDaily minutes'),
            const SizedBox(height: 12),
            _buildPatternRow(Icons.wb_sunny, 'Peak Study Time', peakHour),
            const SizedBox(height: 12),
            _buildPatternRow(Icons.book, 'Most Studied', mostStudied),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 15),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildWeakSpotCard(BuildContext context, WeakSpotAnalysis weakSpot) {
    final color = _getMasteryColor(weakSpot.masteryLevel);

    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {
          // Navigate to weak spot detail
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('View details for ${weakSpot.topic}'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      weakSpot.subject,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                weakSpot.topic,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              LinearProgressIndicator(
                value: weakSpot.masteryLevel,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(weakSpot.masteryLevel * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getUrgencyColor(weakSpot.urgency)
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      weakSpot.urgency.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: _getUrgencyColor(weakSpot.urgency),
                      ),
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

  Widget _buildInsightCard(BuildContext context, Map<String, dynamic> insight) {
    final type = insight['type'] as String;
    final title = insight['title'] as String;
    final description = insight['description'] as String;
    final icon = insight['icon'] as String;

    Color bgColor;
    Color textColor;
    switch (type) {
      case 'positive':
        bgColor = Colors.green.withValues(alpha: 0.1);
        textColor = Colors.green;
        break;
      case 'warning':
        bgColor = Colors.orange.withValues(alpha: 0.1);
        textColor = Colors.orange;
        break;
      default:
        bgColor = Colors.blue.withValues(alpha: 0.1);
        textColor = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(
              icon,
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getMasteryColor(double mastery) {
    if (mastery >= 0.8) return Colors.green;
    if (mastery >= 0.6) return Colors.yellow[700]!;
    if (mastery >= 0.4) return Colors.orange;
    return Colors.red;
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow[700]!;
      default:
        return Colors.green;
    }
  }
}
