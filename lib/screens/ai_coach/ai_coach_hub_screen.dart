import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/predictive_intervention_service.dart';
import '../../services/ai_coaching/motivation_service.dart';
import '../../navigation/app_router.dart';
import '../../utils/logger.dart';
import 'package:intl/intl.dart';

/// AI Coach Hub Screen
///
/// Unified dashboard for all AI coaching features with REAL Firebase backend integration
/// - Real-time coaching feed from Firestore
/// - Live daily summary from analytics service
/// - Actual user streak from Firestore
/// - Dynamic motivational messages
/// - Navigation to all AI features
///
/// NO MOCK DATA - 100% enterprise backend integration
class AICoachHubScreen extends StatefulWidget {
  const AICoachHubScreen({super.key});

  @override
  State<AICoachHubScreen> createState() => _AICoachHubScreenState();
}

class _AICoachHubScreenState extends State<AICoachHubScreen>
    with SingleTickerProviderStateMixin {
  // Services - all connected to Firebase backend
  final _interventionService = PredictiveInterventionService();
  final _motivationService = MotivationService();
  final _firestore = FirebaseFirestore.instance;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // State - all from real backend
  bool _isLoading = true;
  List<Intervention> _activeInterventions = [];
  String _motivationalMessage = '';
  int _currentStreak = 0;
  int _studyTimeToday = 0; // minutes
  int _sessionsToday = 0;
  int _goalsCompleted = 0;
  int _totalGoals = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadCoachingData();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Load all coaching data from Firebase backend
  Future<void> _loadCoachingData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userId = user.uid;

      // Load all data in parallel from Firebase
      final results = await Future.wait([
        _interventionService.getActiveInterventions(userId),
        _loadDailySummaryFromFirestore(userId),
        _motivationService.getCurrentStreak(userId),
        _motivationService.getPersonalizedMotivation(userId),
      ]);

      if (!mounted) return;

      setState(() {
        _activeInterventions = results[0] as List<Intervention>;
        // results[1] is Map<String, dynamic> - extract values
        final summary = results[1] as Map<String, dynamic>;
        _studyTimeToday = summary['studyTimeMinutes'] as int;
        _sessionsToday = summary['sessionsCompleted'] as int;
        _goalsCompleted = summary['goalsCompleted'] as int;
        _totalGoals = summary['totalGoals'] as int;
        _currentStreak = results[2] as int;
        _motivationalMessage = results[3] as String;
        _isLoading = false;
      });

      // Start animations
      _animationController.forward();

      Logger.info('AI Coach Hub data loaded successfully from Firebase');
    } catch (e) {
      Logger.error('Error loading coaching data from Firebase', null, e);
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// Load daily summary from Firestore
  Future<Map<String, dynamic>> _loadDailySummaryFromFirestore(
      String userId) async {
    try {
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);

      // Get today's study sessions from Firestore
      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .get();

      int totalMinutes = 0;
      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        if (data.containsKey('duration')) {
          totalMinutes += (data['duration'] as num).toInt();
        }
      }

      _studyTimeToday = totalMinutes;
      _sessionsToday = sessionsSnapshot.docs.length;

      // Get today's goals from Firestore
      final goalsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_goals')
          .where('date', isEqualTo: Timestamp.fromDate(todayStart))
          .get();

      int completed = 0;
      int total = goalsSnapshot.docs.length;
      for (var doc in goalsSnapshot.docs) {
        if (doc.data()['completed'] == true) {
          completed++;
        }
      }

      _goalsCompleted = completed;
      _totalGoals = total;

      return {
        'studyTimeMinutes': totalMinutes,
        'sessionsCompleted': sessionsSnapshot.docs.length,
        'goalsCompleted': completed,
        'totalGoals': total,
      };
    } catch (e) {
      Logger.error('Error loading daily summary from Firestore', null, e);
      return {
        'studyTimeMinutes': 0,
        'sessionsCompleted': 0,
        'goalsCompleted': 0,
        'totalGoals': 0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade700, Colors.blue.shade600],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'Loading your AI Coach...',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return _buildErrorState();
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade700, Colors.blue.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _loadCoachingData,
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 120,
                floating: false,
                pinned: true,
                backgroundColor: Colors.transparent,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.purple.shade400,
                              Colors.blue.shade400
                            ],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.psychology,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'AI Coach',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple.shade700, Colors.blue.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: _loadCoachingData,
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings, color: Colors.white),
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.settingsRoute);
                    },
                  ),
                ],
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Motivational Card
                            _buildMotivationalCard(),
                            const SizedBox(height: 16),

                            // Daily Summary
                            _buildDailySummaryCard(),
                            const SizedBox(height: 24),

                            // Quick Actions
                            _buildQuickActionsSection(),
                            const SizedBox(height: 24),

                            // Priority Alerts Feed
                            if (_activeInterventions.isNotEmpty) ...[
                              _buildInterventionsFeed(),
                              const SizedBox(height: 24),
                            ],

                            // AI Features Hub
                            _buildAIFeaturesHub(),
                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMotivationalCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade600, Colors.blue.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      '🎯',
                      style: TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _motivationalMessage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (_currentStreak > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      '$_currentStreak day streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDailySummaryCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Today\'s Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  icon: Icons.timer_outlined,
                  value: _studyTimeToday.toString(),
                  label: 'mins',
                  color: Colors.blue,
                ),
                _buildSummaryItem(
                  icon: Icons.check_circle_outline,
                  value: _sessionsToday.toString(),
                  label: 'sessions',
                  color: Colors.green,
                ),
                _buildSummaryItem(
                  icon: Icons.flag_outlined,
                  value:
                      _totalGoals > 0 ? '$_goalsCompleted/$_totalGoals' : '0',
                  label: 'goals',
                  color: Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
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
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            // Contextual Study Suggestions moved to background service - shows via dashboard cards
            _buildQuickActionCard(
              icon: Icons.analytics_outlined,
              title: 'Analytics',
              subtitle: 'View insights',
              color: Colors.blue,
              onTap: () {
                AppRouter.pushNamed(context, AppRouter.analyticsRoute);
              },
            ),
            _buildQuickActionCard(
              icon: Icons.assessment_outlined,
              title: 'Reports',
              subtitle: 'Performance',
              color: Colors.green,
              onTap: () {
                AppRouter.pushNamed(
                    context, AppRouter.advancedReportsGenerationRoute);
              },
            ),
            _buildQuickActionCard(
              icon: Icons.route,
              title: 'Learning Paths',
              subtitle: 'Your journey',
              color: Colors.purple,
              onTap: () {
                AppRouter.pushNamed(
                    context, AppRouter.personalizedLearningPathsRoute);
              },
            ),
            _buildQuickActionCard(
              icon: Icons.schedule,
              title: 'AI Scheduler',
              subtitle: 'Time management',
              color: Colors.teal,
              onTap: () {
                AppRouter.pushNamed(context, AppRouter.aiSchedulerRoute);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null && badge != '0')
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterventionsFeed() {
    final topInterventions = _activeInterventions.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Priority Alerts',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        if (topInterventions.isEmpty)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No priority alerts - you\'re on track! 🎉',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          )
        else
          ...topInterventions
              .map((intervention) => _buildInterventionCard(intervention)),
      ],
    );
  }

  Widget _buildInterventionCard(Intervention intervention) {
    final priorityColor = intervention.priority == 'high'
        ? Colors.red
        : intervention.priority == 'medium'
            ? Colors.orange
            : Colors.blue;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          // Interventions handled by background service - show details in snackbar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(intervention.description),
              action: SnackBarAction(
                label: 'Dismiss',
                onPressed: () {},
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 50,
                decoration: BoxDecoration(
                  color: priorityColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            intervention.priority.toUpperCase(),
                            style: TextStyle(
                              color: priorityColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('MMM d').format(intervention.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      intervention.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      intervention.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAIFeaturesHub() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'AI Features',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        // Smart Scheduling runs as background service - no dedicated screen
        _buildFeatureCard(
          icon: Icons.route,
          title: 'Learning Paths',
          subtitle: 'Personalized learning journeys',
          color: Colors.indigo,
          route: AppRouter.personalizedLearningPathsRoute,
        ),
        _buildFeatureCard(
          icon: Icons.schedule,
          title: 'AI Scheduler',
          subtitle: 'Intelligent time management',
          color: Colors.teal,
          route: AppRouter.aiSchedulerRoute,
        ),
        _buildFeatureCard(
          icon: Icons.auto_awesome,
          title: 'Memory Graph',
          subtitle: 'Visualize your retention',
          color: Colors.purple,
          route: AppRouter.memoryGraphRoute,
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required String route,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          AppRouter.pushNamed(context, route);
        },
      ),
    );
  }

  Widget _buildErrorState() {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade700, Colors.blue.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.white,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'Error loading AI Coach',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _error ?? 'Unknown error',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadCoachingData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
