import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/predictive_intervention_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';

/// Predictive Intervention Dashboard
/// Displays at-risk detection alerts, intervention recommendations,
/// performance forecasting, and proactive study suggestions
class PredictiveInterventionScreen extends StatefulWidget {
  const PredictiveInterventionScreen({super.key});

  @override
  State<PredictiveInterventionScreen> createState() =>
      _PredictiveInterventionScreenState();
}

class _PredictiveInterventionScreenState
    extends State<PredictiveInterventionScreen>
    with SingleTickerProviderStateMixin {
  final PredictiveInterventionService _interventionService =
      PredictiveInterventionService();
  late TabController _tabController;
  bool _isLoading = true;
  List<Intervention> _activeInterventions = [];
  List<Intervention> _allInterventions = [];
  Map<String, dynamic>? _riskAssessment;
  List<Map<String, dynamic>> _recommendations = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadInterventionData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInterventionData() async {
    setState(() => _isLoading = true);

    try {
      final userId = context.read<AuthProvider>().user?.id;
      if (userId == null) return;

      // Get active interventions
      _activeInterventions =
          await _interventionService.getActiveInterventions(userId);

      // Get all interventions (both active and dismissed) from Firestore directly
      final interventionDocs = await FirebaseFirestore.instance
          .collection('interventions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      _allInterventions = interventionDocs.docs
          .map((doc) => Intervention.fromMap(doc.data()))
          .toList();

      // Check and create new interventions if needed
      await _interventionService.checkAndCreateInterventions(userId: userId);

      // Refresh active interventions after check
      _activeInterventions =
          await _interventionService.getActiveInterventions(userId);

      // Build risk assessment data
      final highPriority =
          _activeInterventions.where((i) => i.priority == 'high').length;
      final mediumPriority =
          _activeInterventions.where((i) => i.priority == 'medium').length;
      final lowPriority =
          _activeInterventions.where((i) => i.priority == 'low').length;

      String riskLevel = 'Low';
      Color riskColor = const Color(0xFF4CAF50);

      if (highPriority > 0) {
        riskLevel = 'High';
        riskColor = const Color(0xFFEF5350);
      } else if (mediumPriority > 1) {
        riskLevel = 'Medium';
        riskColor = const Color(0xFFFFA726);
      }

      _riskAssessment = {
        'level': riskLevel,
        'color': riskColor,
        'highPriority': highPriority,
        'mediumPriority': mediumPriority,
        'lowPriority': lowPriority,
        'totalActive': _activeInterventions.length,
      };

      // Build recommendations from interventions
      _recommendations = _activeInterventions
          .where((i) => i.actionItems.isNotEmpty)
          .map((i) => {
                'title': i.title,
                'actions': i.actionItems,
                'priority': i.priority,
                'type': i.type,
              })
          .toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading interventions: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Predictive Interventions',
          style: ResponsiveTypography.headline2(context)
              .copyWith(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadInterventionData,
            tooltip: 'Refresh Data',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfoDialog(),
            tooltip: 'About Interventions',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Active', icon: Icon(Icons.warning_amber)),
            Tab(text: 'History', icon: Icon(Icons.history)),
            Tab(text: 'Insights', icon: Icon(Icons.insights)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildActiveTab(),
                _buildHistoryTab(),
                _buildInsightsTab(),
              ],
            ),
    );
  }

  Widget _buildActiveTab() {
    return RefreshIndicator(
      onRefresh: _loadInterventionData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Risk Assessment Card
            if (_riskAssessment != null) _buildRiskAssessmentCard(),

            const SizedBox(height: 24),

            // Active Interventions Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Active Interventions',
                  style: ResponsiveTypography.headline3(context)
                      .copyWith(color: Colors.white),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_activeInterventions.length} Active',
                    style: ResponsiveTypography.body2(context)
                        .copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Interventions List
            if (_activeInterventions.isEmpty)
              GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle,
                          size: 64, color: const Color(0xFF4CAF50)),
                      const SizedBox(height: 16),
                      Text(
                        "You're On Track!",
                        style: ResponsiveTypography.headline3(context)
                            .copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No active interventions needed. Keep up the great work!',
                        textAlign: TextAlign.center,
                        style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._activeInterventions.map((intervention) =>
                  _buildInterventionCard(intervention, isActive: true)),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskAssessmentCard() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _riskAssessment!['color'].withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _riskAssessment!['color'].withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: Icon(Icons.shield,
                      color: _riskAssessment!['color'], size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Risk Assessment',
                        style: ResponsiveTypography.headline3(context)
                            .copyWith(color: Colors.white),
                      ),
                      Text(
                        'Current Status',
                        style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _riskAssessment!['level'],
                      style: ResponsiveTypography.headline2(context).copyWith(
                        color: _riskAssessment!['color'],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Risk Level',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Priority Breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildPriorityBadge(
                  'High',
                  _riskAssessment!['highPriority'],
                  const Color(0xFFEF5350),
                ),
                _buildPriorityBadge(
                  'Medium',
                  _riskAssessment!['mediumPriority'],
                  const Color(0xFFFFA726),
                ),
                _buildPriorityBadge(
                  'Low',
                  _riskAssessment!['lowPriority'],
                  const Color(0xFF4CAF50),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$count',
            style: ResponsiveTypography.headline3(context)
                .copyWith(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: ResponsiveTypography.body2(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.8)),
        ),
      ],
    );
  }

  Widget _buildInterventionCard(Intervention intervention,
      {required bool isActive}) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Priority Indicator
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _getPriorityGradient(intervention.priority),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _getInterventionIcon(intervention.type),
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              intervention.title,
                              style: ResponsiveTypography.title1(context)
                                  .copyWith(color: Colors.white),
                            ),
                          ),
                          _buildPriorityChip(intervention.priority),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTimeAgo(intervention.createdAt),
                        style: ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Description
            Text(
              intervention.description,
              style: ResponsiveTypography.body1(context)
                  .copyWith(color: Colors.white.withValues(alpha: 0.9)),
            ),
            // Subject/Topic Info
            if (intervention.subject != null || intervention.topic != null) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (intervention.subject != null)
                    _buildMetricChip('Subject', intervention.subject!),
                  if (intervention.topic != null)
                    _buildMetricChip('Topic', intervention.topic!),
                ],
              ),
            ],
            // Suggested Actions
            if (intervention.actionItems.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lightbulb_outline,
                            color: Color(0xFFFFA726), size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Suggested Actions',
                          style: ResponsiveTypography.title3(context)
                              .copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...intervention.actionItems.map((action) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  color: Color(0xFF4CAF50), size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  action,
                                  style: ResponsiveTypography.body2(context)
                                      .copyWith(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
            ],
            // Actions
            if (isActive) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _dismissIntervention(intervention),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Dismiss'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _acknowledgeIntervention(intervention),
                    icon: const Icon(Icons.done, size: 18),
                    label: const Text('Take Action'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667eea),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityChip(String priority) {
    Color color;
    switch (priority.toLowerCase()) {
      case 'high':
        color = const Color(0xFFEF5350);
        break;
      case 'medium':
        color = const Color(0xFFFFA726);
        break;
      default:
        color = const Color(0xFF4CAF50);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        priority.toUpperCase(),
        style: ResponsiveTypography.caption1(context)
            .copyWith(color: color, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }

  Widget _buildMetricChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF667eea).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: ResponsiveTypography.caption1(context)
                .copyWith(color: Colors.white.withValues(alpha: 0.7)),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: ResponsiveTypography.caption1(context).copyWith(
              color: const Color(0xFF667eea),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    final completedInterventions =
        _allInterventions.where((i) => !!i.isDismissed).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Intervention History',
                style: ResponsiveTypography.headline3(context)
                    .copyWith(color: Colors.white),
              ),
              Text(
                '${completedInterventions.length} Total',
                style: ResponsiveTypography.body2(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (completedInterventions.isEmpty)
            GlassCard(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.history,
                        size: 64, color: Colors.white.withValues(alpha: 0.3)),
                    const SizedBox(height: 16),
                    Text(
                      'No History Yet',
                      style: ResponsiveTypography.headline3(context)
                          .copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Completed interventions will appear here',
                      textAlign: TextAlign.center,
                      style: ResponsiveTypography.body2(context)
                          .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...completedInterventions.map((intervention) =>
                _buildInterventionCard(intervention, isActive: false)),
        ],
      ),
    );
  }

  Widget _buildInsightsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Performance Forecast Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.trending_up,
                            color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Performance Forecast',
                              style: ResponsiveTypography.headline3(context)
                                  .copyWith(color: Colors.white),
                            ),
                            Text(
                              'Next 7 Days',
                              style: ResponsiveTypography.body2(context)
                                  .copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildForecastItem(
                    'Study Consistency',
                    'Improving',
                    const Color(0xFF4CAF50),
                    Icons.trending_up,
                  ),
                  _buildForecastItem(
                    'Quiz Performance',
                    'Stable',
                    const Color(0xFF2196F3),
                    Icons.horizontal_rule,
                  ),
                  _buildForecastItem(
                    'Engagement Level',
                    'Needs Attention',
                    const Color(0xFFFFA726),
                    Icons.trending_down,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Recommendations Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome,
                          color: Color(0xFFFFA726), size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'AI Recommendations',
                        style: ResponsiveTypography.headline3(context)
                            .copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_recommendations.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Keep up the great work! No specific recommendations at this time.',
                        style: ResponsiveTypography.body1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    )
                  else
                    ..._recommendations.take(5).map((rec) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rec['title'],
                                  style: ResponsiveTypography.title2(context)
                                      .copyWith(color: Colors.white),
                                ),
                                const SizedBox(height: 8),
                                ...List<String>.from(rec['actions'])
                                    .map((action) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.arrow_right,
                                                  color: Color(0xFF667eea),
                                                  size: 18),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  action,
                                                  style: ResponsiveTypography
                                                          .body2(context)
                                                      .copyWith(
                                                          color: Colors.white),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )),
                              ],
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Statistics Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Intervention Statistics',
                    style: ResponsiveTypography.headline3(context)
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn(
                        'Total',
                        '${_allInterventions.length}',
                        Icons.list_alt,
                        const Color(0xFF667eea),
                      ),
                      _buildStatColumn(
                        'Completed',
                        '${_allInterventions.where((i) => !!i.isDismissed).length}',
                        Icons.check_circle,
                        const Color(0xFF4CAF50),
                      ),
                      _buildStatColumn(
                        'Active',
                        '${_activeInterventions.length}',
                        Icons.pending,
                        const Color(0xFFFFA726),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecastItem(
      String label, String status, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: ResponsiveTypography.body1(context)
                  .copyWith(color: Colors.white),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: ResponsiveTypography.caption1(context)
                  .copyWith(color: color, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: ResponsiveTypography.headline2(context)
              .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: ResponsiveTypography.body2(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.7)),
        ),
      ],
    );
  }

  List<Color> _getPriorityGradient(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return [const Color(0xFFEF5350), const Color(0xFFE57373)];
      case 'medium':
        return [const Color(0xFFFFA726), const Color(0xFFFFB74D)];
      default:
        return [const Color(0xFF4CAF50), const Color(0xFF66BB6A)];
    }
  }

  Future<void> _acknowledgeIntervention(Intervention intervention) async {
    try {
      // Mark intervention as dismissed (acknowledged)
      await _interventionService.dismissIntervention(intervention.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intervention acknowledged!')),
        );
        _loadInterventionData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _dismissIntervention(Intervention intervention) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Dismiss Intervention?',
          style: ResponsiveTypography.headline3(context)
              .copyWith(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to dismiss this intervention?',
          style: ResponsiveTypography.body1(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.7))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF5350),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Dismiss',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _interventionService.dismissIntervention(intervention.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Intervention dismissed')),
          );
          _loadInterventionData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Color(0xFF667eea), size: 28),
            const SizedBox(width: 12),
            Text(
              'About Interventions',
              style: ResponsiveTypography.headline3(context)
                  .copyWith(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Predictive interventions use AI to detect potential learning issues before they become problems.',
                style: ResponsiveTypography.body1(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.9)),
              ),
              const SizedBox(height: 16),
              _buildInfoItem(
                'High Priority',
                'Requires immediate attention to prevent learning setbacks',
              ),
              _buildInfoItem(
                'Medium Priority',
                'Should be addressed soon to maintain progress',
              ),
              _buildInfoItem(
                'Low Priority',
                'Optional improvements to enhance learning',
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667eea),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Got It',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: ResponsiveTypography.title3(context).copyWith(
              color: const Color(0xFF667eea),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: ResponsiveTypography.body2(context)
                .copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  IconData _getInterventionIcon(InterventionType type) {
    switch (type) {
      case InterventionType.fallingBehind:
        return Icons.event_busy;
      case InterventionType.forgettingRisk:
        return Icons.psychology;
      case InterventionType.strugglingTopic:
        return Icons.trending_down;
      case InterventionType.recommendReview:
        return Icons.event_repeat;
      case InterventionType.motivationalBoost:
        return Icons.emoji_events;
    }
  }
}
