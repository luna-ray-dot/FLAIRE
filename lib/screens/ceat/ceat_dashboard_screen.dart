import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/ceat/ceat_engine_service.dart';
import '../../services/ceat/ceat_analytics_service.dart';
import '../../models/ceat/pedagogy_style.dart';
import '../../widgets/ceat/emotional_state_widget.dart';
import '../../widgets/ceat/cognitive_load_gauge.dart';
import '../../widgets/ceat/memory_review_calendar.dart';
import '../../widgets/ceat/motivation_insights_card.dart';
import '../../widgets/ceat/adaptation_timeline.dart';
import '../../navigation/app_router.dart';

/// CEAT Dashboard - Cognitive-Emotional Adaptive Tutor Insights
///
/// Displays real-time adaptive learning insights:
/// - Emotional state tracking
/// - Cognitive load monitoring
/// - Spaced repetition schedule
/// - Motivation profile
/// - Adaptation history
class CEATDashboardScreen extends StatefulWidget {
  const CEATDashboardScreen({super.key});

  @override
  State<CEATDashboardScreen> createState() => _CEATDashboardScreenState();
}

class _CEATDashboardScreenState extends State<CEATDashboardScreen>
    with SingleTickerProviderStateMixin {
  final CEATEngineService _ceatEngine = CEATEngineService();
  // ignore: unused_field - Reserved for future CEAT analytics integration
  final CEATAnalyticsService _ceatAnalytics = CEATAnalyticsService();
  late TabController _tabController;

  String? _userId;
  AdaptiveResponse? _latestAdaptation;
  bool _isLoading = true;
  String? _errorMessage;

  // Real statistics from Firestore
  int _dueThisWeek = 0;
  int _masteredConcepts = 0;
  double _userPerformance = 0.0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Defer loading to avoid issues with context/providers
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _errorMessage =
              'Please sign in to view your adaptive learning insights';
          _isLoading = false;
        });
        return;
      }

      _userId = user.uid;

      // Calculate real user performance from recent study sessions
      await _calculateUserPerformance();

      // Calculate real review statistics
      await _calculateReviewStatistics();

      // Get latest adaptation with calculated performance
      final adaptation = await _ceatEngine.adapt(
        userId: _userId!,
        sessionId: 'dashboard_${DateTime.now().millisecondsSinceEpoch}',
        concepts: [],
        performance: _userPerformance,
      );

      setState(() {
        _latestAdaptation = adaptation;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load adaptive insights: $e';
        _isLoading = false;
      });
    }
  }

  /// Calculate user performance from recent flashcard reviews
  Future<void> _calculateUserPerformance() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: _userId)
          .where('reviewedAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      if (reviewsSnapshot.docs.isEmpty) {
        _userPerformance = 0.75; // Default for new users
        return;
      }

      // Calculate average performance: success rate weighted by difficulty
      int totalReviews = 0;
      double totalScore = 0.0;

      for (var doc in reviewsSnapshot.docs) {
        final data = doc.data();
        final quality = data['quality'] ?? 0;

        // Convert quality (0-5) to performance (0-1)
        // Quality 3+ = successful review
        if (quality >= 3) {
          totalScore += 1.0;
        } else {
          totalScore += quality / 5.0; // Partial credit for effort
        }
        totalReviews++;
      }

      _userPerformance = totalReviews > 0 ? totalScore / totalReviews : 0.75;
      _userPerformance = _userPerformance.clamp(0.0, 1.0);
    } catch (e) {
      debugPrint('Error calculating user performance: $e');
      _userPerformance = 0.75; // Default fallback
    }
  }

  /// Calculate review statistics (this week and mastered)
  Future<void> _calculateReviewStatistics() async {
    try {
      final now = DateTime.now();
      final weekEnd = now.add(const Duration(days: 7));

      // Get all user's flashcards
      final flashcardsSnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: _userId)
          .get();

      int dueThisWeek = 0;
      int mastered = 0;

      for (var doc in flashcardsSnapshot.docs) {
        final data = doc.data();

        // Check mastery: reviewCount >= 5 AND easeFactor >= 2.5
        final reviewCount = data['reviewCount'] ?? 0;
        final easeFactor = (data['easeFactor'] ?? 2.5) as num;

        if (reviewCount >= 5 && easeFactor >= 2.5) {
          mastered++;
        }

        // Check if due this week
        final nextReviewDate = data['nextReviewDate'] as Timestamp?;
        if (nextReviewDate != null) {
          final nextReview = nextReviewDate.toDate();
          if (nextReview.isBefore(weekEnd) && nextReview.isAfter(now)) {
            dueThisWeek++;
          }
        } else {
          // New cards are due now (within this week)
          dueThisWeek++;
        }
      }

      _dueThisWeek = dueThisWeek;
      _masteredConcepts = mastered;
    } catch (e) {
      debugPrint('Error calculating review statistics: $e');
      _dueThisWeek = 0;
      _masteredConcepts = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🧠 Adaptive Learning Insights'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUserData,
            tooltip: 'Refresh insights',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showCEATInfo(context),
            tooltip: 'About CEAT',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.insights), text: 'Overview'),
            Tab(icon: Icon(Icons.calendar_today), text: 'Review'),
            Tab(icon: Icon(Icons.timeline), text: 'History'),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading adaptive insights...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.orange),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadUserData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_latestAdaptation == null) {
      return const Center(
        child: Text('No adaptive data available'),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab(),
        _buildReviewTab(),
        _buildHistoryTab(),
      ],
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadUserData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Access Section - NEW
            _buildQuickAccessSection(),
            const SizedBox(height: 24),

            // Emotional State Card
            EmotionalStateWidget(
              emotionalState: _latestAdaptation!.emotionalState,
            ),
            const SizedBox(height: 16),

            // Cognitive Load Gauge
            CognitiveLoadGauge(
              cognitiveMetrics: _latestAdaptation!.cognitiveMetrics,
            ),
            const SizedBox(height: 16),

            // Motivation Insights
            if (_latestAdaptation!.motivationProfile != null)
              MotivationInsightsCard(
                motivationProfile: _latestAdaptation!.motivationProfile!,
              ),
            const SizedBox(height: 16),

            // Recommendations Card
            _buildRecommendationsCard(),
            const SizedBox(height: 16),

            // Current Pedagogy Style
            _buildPedagogyStyleCard(),
            const SizedBox(height: 16),

            // Encouragement Card
            if (_latestAdaptation!.encouragement.isNotEmpty)
              _buildEncouragementCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spaced Repetition Schedule',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Concepts optimized for long-term retention',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),

          // Memory Review Calendar
          MemoryReviewCalendar(
            userId: _userId!,
            conceptsDue: _latestAdaptation!.conceptsDueForReview,
          ),
          const SizedBox(height: 24),

          // Quick Stats
          _buildReviewStats(),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Adaptation History',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'How your learning experience has been personalized',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),

          // Adaptation Timeline
          AdaptationTimeline(userId: _userId!),
        ],
      ),
    );
  }

  Widget _buildQuickAccessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🚀 Quick Access',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Dive deeper into your adaptive learning insights',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              // Emotion Tracking runs as background service - replaced with Memory Graph
              child: _buildQuickAccessCard(
                title: 'Memory Graph',
                subtitle: 'Spaced repetition',
                icon: Icons.psychology,
                gradient: [Colors.teal.shade400, Colors.teal.shade700],
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.memoryGraphRoute,
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickAccessCard(
                title: 'Learning Paths',
                subtitle: 'Your journey',
                icon: Icons.route,
                gradient: [Colors.purple.shade400, Colors.purple.shade700],
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.personalizedLearningPathsRoute,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickAccessCard(
                title: 'Motivation Profile',
                subtitle: 'Learn your style',
                icon: Icons.trending_up,
                gradient: [Colors.orange.shade400, Colors.orange.shade700],
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.motivationProfileRoute,
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickAccessCard(
                title: 'CEAT Overview',
                subtitle: 'Full dashboard',
                icon: Icons.analytics,
                gradient: [Colors.blue.shade400, Colors.blue.shade700],
                onTap: () {
                  // Already on CEAT dashboard - could scroll to top or show message
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('You are already on the CEAT Dashboard')),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildQuickAccessCard(
          title: 'Full Analytics',
          subtitle: 'View comprehensive CEAT metrics and insights',
          icon: Icons.assessment,
          gradient: [Colors.green.shade400, Colors.green.shade700],
          onTap: () {
            // Scroll to analytics section or stay on dashboard
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Viewing full CEAT analytics on this page')),
            );
          },
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
    bool isFullWidth = false,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: EdgeInsets.all(isFullWidth ? 20 : 16),
          child: isFullWidth
              ? Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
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
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    final recommendations = _latestAdaptation!.recommendations;

    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber),
                SizedBox(width: 8),
                Text(
                  'Recommendations',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...recommendations.map((rec) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  ', style: TextStyle(fontSize: 16)),
                      Expanded(
                        child: Text(
                          rec,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildPedagogyStyleCard() {
    final style = _latestAdaptation!.pedagogyStyle;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.school, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Current Teaching Style',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStyleRow('Complexity', style.complexity.name,
                _getComplexityColor(style.complexity)),
            _buildStyleRow('Tone', style.tone.name, _getToneColor(style.tone)),
            _buildStyleRow('Approach', style.approach.name,
                _getApproachColor(style.approach)),
            _buildStyleRow('Examples', '${style.exampleCount}', Colors.purple),
            if (style.visualAids)
              const Chip(
                label: Text('📊 Visual aids enabled'),
                backgroundColor: Color(0xFFE3F2FD),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyleRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEncouragementCard() {
    return Card(
      elevation: 2,
      color: const Color(0xFFFFF3E0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.emoji_emotions, color: Colors.orange, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _latestAdaptation!.encouragement,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewStats() {
    final conceptsDue = _latestAdaptation!.conceptsDueForReview;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Review Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Due Today',
                  conceptsDue.length.toString(),
                  Colors.red,
                  Icons.event_available,
                ),
                _buildStatItem(
                  'This Week',
                  _dueThisWeek.toString(),
                  Colors.orange,
                  Icons.calendar_view_week,
                ),
                _buildStatItem(
                  'Mastered',
                  _masteredConcepts.toString(),
                  Colors.green,
                  Icons.check_circle,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      ],
    );
  }

  Color _getComplexityColor(ComplexityLevel level) {
    switch (level) {
      case ComplexityLevel.fundamental:
        return Colors.green;
      case ComplexityLevel.simple:
        return Colors.lightGreen;
      case ComplexityLevel.intermediate:
        return Colors.orange;
      case ComplexityLevel.advanced:
        return Colors.red;
    }
  }

  Color _getToneColor(Tone tone) {
    switch (tone) {
      case Tone.encouraging:
        return Colors.green;
      case Tone.patient:
        return Colors.blue;
      case Tone.challenging:
        return Colors.red;
      case Tone.friendly:
        return Colors.purple;
      case Tone.collaborative:
        return Colors.teal;
      case Tone.gentle:
        return Colors.pink;
      case Tone.enthusiastic:
        return Colors.orange;
    }
  }

  Color _getApproachColor(Approach approach) {
    switch (approach) {
      case Approach.analogyBased:
        return Colors.purple;
      case Approach.storyBased:
        return Colors.pink;
      case Approach.stepByStep:
        return Colors.blue;
      case Approach.problemBased:
        return Colors.red;
      case Approach.socratic:
        return Colors.teal;
      case Approach.balanced:
        return Colors.green;
      case Approach.visualBased:
        return Colors.orange;
      case Approach.exampleHeavy:
        return Colors.indigo;
    }
  }

  void _showCEATInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🧠 About CEAT'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cognitive-Emotional Adaptive Tutor',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text(
                'CEAT personalizes your learning experience in real-time by:',
              ),
              SizedBox(height: 8),
              Text(
                  '• Detecting your emotional state (frustrated, engaged, etc.)'),
              Text('• Monitoring cognitive load and fatigue'),
              Text('• Adapting teaching style and complexity'),
              Text('• Optimizing spaced repetition schedule'),
              Text('• Providing personalized encouragement'),
              SizedBox(height: 12),
              Text(
                'All powered by research-backed algorithms and AI.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}
