// ignore_for_file: duplicate_import
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../navigation/app_router.dart';
import '../../services/dashboard_2_service.dart';
import '../../services/analytics_service.dart';
import '../../models/dashboard_widget_data.dart';
import '../../widgets/dashboard/mastery_visualization_widget.dart';
import '../../widgets/dashboard/subject_xp_widget.dart';
import '../../widgets/dashboard/weak_spot_alert_widget.dart';
import '../../widgets/dashboard/battle_suggestion_widget.dart';
import '../../widgets/dashboard/friend_activity_feed_widget.dart';
import '../../widgets/dashboard/xp_decay_warning_widget.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../widgets/gamification/gamification_dashboard.dart';
import '../../widgets/observer/view_only_mode_widgets.dart';
import '../../utils/logger.dart';
import '../../config/payment_config.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../marketplace/my_earnings_screen.dart';
import '../marketplace/publish_note_screen.dart';
import '../../l10n/app_localizations.dart';

/// Main Dashboard Screen - Enterprise QOP Dashboard with Real-Time Mastery, AI Insights, and Social Features
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dashboardService = Dashboard2Service();
  final _analytics = AnalyticsService();
  bool _isLoading = true;
  bool _isCheckingSubscription = true;
  Map<String, dynamic>? _dashboardData;
  String? _error;

  // Performance tracking
  DateTime? _loadStartTime;
  int _widgetRenderCount = 0;

  @override
  void initState() {
    super.initState();
    _trackScreenView();
    _initializeSubscription();
  }

  /// Track dashboard screen view
  void _trackScreenView() {
    _analytics.logEvent(
      eventName: 'screen_view',
      parameters: {
        'screen_name': 'DashboardScreen',
        'screen_class': 'DashboardScreen',
      },
    );
  }

  @override
  void dispose() {
    // Track session duration
    if (_loadStartTime != null) {
      final sessionDuration = DateTime.now().difference(_loadStartTime!);
      _analytics.logEvent(
        eventName: 'dashboard_session_end',
        parameters: {
          'session_duration_seconds': sessionDuration.inSeconds,
          'widgets_rendered': _widgetRenderCount,
        },
      );
    }
    super.dispose();
  }

  Future<void> _initializeSubscription() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      // User not logged in, redirect to login
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      }
      return;
    }

    // Skip subscription checks - allow free access in testing mode
    if (mounted) {
      setState(() {
        _isCheckingSubscription = false;
      });
    }

    // Load dashboard data after subscription check
    await _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    _loadStartTime = DateTime.now();

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final user = firebase_auth.FirebaseAuth.instance.currentUser;
      if (user == null) {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
        return;
      }

      // Load dashboard data using Dashboard2Service
      final data = await _dashboardService.getDashboardData(user.uid);

      // Calculate load time
      final loadDuration = DateTime.now().difference(_loadStartTime!);
      Logger.info('Dashboard loaded in ${loadDuration.inMilliseconds}ms');

      // Track performance
      _analytics.logEvent(
        eventName: 'dashboard_load_complete',
        parameters: {
          'load_time_ms': loadDuration.inMilliseconds,
          'user_id': user.uid,
        },
      );

      if (mounted) {
        setState(() {
          _dashboardData = data;
          _isLoading = false;
          _widgetRenderCount = 0; // Reset counter
        });
      }
    } catch (e) {
      Logger.error('Dashboard load error: $e');

      // Track error
      _analytics.logEvent(
        eventName: 'dashboard_load_error',
        parameters: {
          'error': e.toString(),
        },
      );

      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading screen while checking subscription
    if (_isCheckingSubscription || _isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'Loading your dashboard...',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        // Fixed background to prevent glitches
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: RefreshIndicator(
            onRefresh: _loadDashboardData,
            child: CustomScrollView(
              slivers: [
                // App Bar
                SliverAppBar(
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  backgroundColor: Colors.black.withValues(alpha: 0.3),
                  leading: IconButton(
                    icon: const Icon(Icons.menu, color: Colors.white),
                    onPressed: () {
                      Scaffold.of(context).openDrawer();
                    },
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      'Dashboard',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.2),
                            Theme.of(context)
                                .colorScheme
                                .secondary
                                .withValues(alpha: 0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    // Battle Arena
                    IconButton(
                      icon:
                          const Icon(Icons.sports_esports, color: Colors.white),
                      tooltip: 'Battle Arena',
                      onPressed: () {
                        AppRouter.pushNamed(context, AppRouter.battleRoute);
                      },
                    ),
                    // Friends
                    IconButton(
                      icon:
                          const Icon(Icons.people_outline, color: Colors.white),
                      tooltip: 'Friends',
                      onPressed: () {
                        AppRouter.pushNamed(context, '/social/friends');
                      },
                    ),
                    // Groups
                    IconButton(
                      icon: const Icon(Icons.groups_outlined,
                          color: Colors.white),
                      tooltip: 'Groups',
                      onPressed: () {
                        AppRouter.pushNamed(context, '/social/groups');
                      },
                    ),
                    // Settings
                    IconButton(
                      icon: const Icon(Icons.settings_outlined,
                          color: Colors.white),
                      onPressed: () {
                        AppRouter.pushNamed(context, AppRouter.settingsRoute);
                      },
                    ),
                  ],
                ),

                // Observer Mode Banner
                const SliverToBoxAdapter(
                  child: ViewOnlyModeBanner(),
                ),

                // Dashboard Content
                if (_error != null)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(context)
                                    ?.errorLoadingDashboard ??
                                'Error loading dashboard',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _loadDashboardData,
                            child: Text(
                                AppLocalizations.of(context)?.tryAgain ??
                                    'Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 16),

                      // Testing Mode Banner
                      if (!PaymentConfig.isPaymentsEnabled)
                        Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.deepOrange.shade600,
                                Colors.orange.shade500,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.science_outlined,
                                  color: Colors.white, size: 32),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      '🧪 TESTING MODE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'No payments required • Free premium access for testing',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                      // === NEW: GAMIFICATION DASHBOARD (TOP PRIORITY) ===
                      Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: const GamificationDashboard(isCompact: true),
                      ),

                      // === PRIORITY 1: XP DECAY WARNINGS (CRITICAL) ===
                      ..._buildXPDecayWarnings(),

                      // === PRIORITY 2: WEAK SPOT ALERTS (HIGH) ===
                      ..._buildWeakSpotAlerts(),

                      // === PRIORITY 3: MASTERY VISUALIZATION (CORE) ===
                      _buildMasteryVisualization(),

                      const SizedBox(height: 16),

                      // === PRIORITY 4: BATTLE SUGGESTIONS (HIGH) ===
                      ..._buildBattleSuggestions(),

                      // === PRIORITY 5: SUBJECT XP CARDS (MEDIUM) ===
                      ..._buildSubjectXPCards(),

                      const SizedBox(height: 16),

                      // === PRIORITY 6: FRIEND ACTIVITY (MEDIUM) ===
                      _buildFriendActivity(),

                      const SizedBox(height: 16),

                      // === PRIORITY 7: MARKETPLACE EARNINGS (NEW) ===
                      _buildMarketplaceEarnings(),

                      // Bottom padding for nav bar
                      const SizedBox(height: 100),
                    ]),
                  ),
              ],
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.dashboardRoute,
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }

  // === XP DECAY WARNINGS ===
  List<Widget> _buildXPDecayWarnings() {
    if (_dashboardData == null) return [];

    final warnings =
        _dashboardData!['xpDecayWarnings'] as List<Map<String, dynamic>>? ?? [];

    // Track rendering of critical widgets
    if (warnings.isNotEmpty) {
      _analytics.logEvent(
        eventName: 'dashboard_xp_decay_warnings_shown',
        parameters: {
          'warning_count': warnings.length,
        },
      );
    }

    return warnings.map((warning) {
      _widgetRenderCount++;
      final data = XPDecayWarningWidgetData(
        subject: warning['subject'] ?? '',
        reason: warning['reason'] ?? '',
        decayAmount: warning['decayAmount'] ?? 0,
        urgency: warning['urgency'] ?? 'medium',
        recommendation: warning['recommendation'] ?? '',
        daysUntilDecay: warning['daysUntilDecay'] ?? 0,
      );

      return XPDecayWarningWidget(
        data: data,
        onTakeAction: () {
          // Track action
          _analytics.logEvent(
            eventName: 'dashboard_xp_decay_action_taken',
            parameters: {
              'subject': warning['subject'],
              'urgency': warning['urgency'],
            },
          );
          // Navigate to study page for this subject
          AppRouter.pushNamed(context, '/study/${warning['subject']}');
        },
      );
    }).toList();
  }

  // === WEAK SPOT ALERTS ===
  List<Widget> _buildWeakSpotAlerts() {
    if (_dashboardData == null) return [];

    final weakSpots =
        (_dashboardData!['weakSpotAlerts'] as List<WeakSpotAlert>?) ?? [];

    // Track weak spot alerts shown
    if (weakSpots.isNotEmpty) {
      _analytics.logEvent(
        eventName: 'dashboard_weak_spots_shown',
        parameters: {
          'weak_spot_count': weakSpots.length,
          'critical_count':
              weakSpots.where((w) => w.urgency == 'critical').length,
        },
      );
    }

    return weakSpots.take(3).map((weakSpot) {
      _widgetRenderCount++;
      final data = WeakSpotAlertWidgetData(
        subject: weakSpot.subject,
        topic: weakSpot.topic,
        masteryLevel: weakSpot.masteryLevel,
        daysSinceReview: weakSpot.daysSinceReview,
        urgency: weakSpot.urgency,
        recommendation: _getWeakSpotRecommendation(weakSpot),
        hasDecayed: weakSpot.hasDecayed,
      );

      return WeakSpotAlertWidget(
        data: data,
        onReviewNow: () {
          // Track action
          _analytics.logEvent(
            eventName: 'dashboard_weak_spot_review_started',
            parameters: {
              'subject': weakSpot.subject,
              'topic': weakSpot.topic,
              'urgency': weakSpot.urgency,
            },
          );
          // Navigate to review for this topic
          AppRouter.pushNamed(
              context, '/review/${weakSpot.subject}/${weakSpot.topic}');
        },
      );
    }).toList();
  }

  // === MASTERY VISUALIZATION ===
  Widget _buildMasteryVisualization() {
    if (_dashboardData == null) return const SizedBox.shrink();

    final snapshot = _dashboardData!['masterySnapshot'] as MasterySnapshot?;
    if (snapshot == null) return const SizedBox.shrink();

    _widgetRenderCount++;
    final data = MasteryWidgetData(
      overallMastery: snapshot.overallMastery,
      subjectMastery: snapshot.subjectMastery,
      improvingSubjects: snapshot.improvingSubjects,
      decliningSubjects: snapshot.decliningSubjects,
      lastUpdated: snapshot.timestamp,
    );

    return MasteryVisualizationWidget(
      data: data,
      onTap: () {
        // Track navigation to analytics
        _analytics.logEvent(
          eventName: 'dashboard_mastery_visualization_tapped',
          parameters: {
            'overall_mastery': snapshot.overallMastery,
          },
        );
        // Navigate to detailed analytics
        AppRouter.pushNamed(context, AppRouter.analyticsRoute);
      },
    );
  }

  // === BATTLE SUGGESTIONS ===
  List<Widget> _buildBattleSuggestions() {
    if (_dashboardData == null) return [];

    final suggestions =
        (_dashboardData!['battleSuggestions'] as List<BattleSuggestion>?) ?? [];

    return suggestions.take(2).map((suggestion) {
      _widgetRenderCount++;
      final data = BattleSuggestionWidgetData(
        subject: suggestion.subject,
        reason: suggestion.reason,
        targetTopics: suggestion.targetTopics,
        battleMode: suggestion.battleMode,
        estimatedXP: suggestion.estimatedXP,
        masteryImpact: suggestion.masteryImpact,
        difficulty: 'medium', // Default difficulty
      );

      return BattleSuggestionWidget(
        data: data,
        onStartBattle: () {
          // Track battle start from suggestion
          _analytics.logEvent(
            eventName: 'dashboard_battle_suggestion_started',
            parameters: {
              'subject': suggestion.subject,
              'battle_mode': suggestion.battleMode,
              'estimated_xp': suggestion.estimatedXP,
            },
          );
          // Navigate to battle creation with pre-filled data
          AppRouter.pushNamed(
            context,
            '/battle/create',
            arguments: {
              'subject': suggestion.subject,
              'topics': suggestion.targetTopics,
              'mode': suggestion.battleMode,
            },
          );
        },
      );
    }).toList();
  }

  // === SUBJECT XP CARDS ===
  List<Widget> _buildSubjectXPCards() {
    if (_dashboardData == null) return [];

    final snapshot = _dashboardData!['masterySnapshot'] as MasterySnapshot?;
    if (snapshot == null) return [];

    return snapshot.subjectMastery.entries.map((entry) {
      _widgetRenderCount++;
      final subject = entry.key;
      final mastery = entry.value;
      final xp = snapshot.subjectXP[subject] ?? 0;
      final level = snapshot.subjectLevels[subject] ?? 1;
      final xpForNext = SubjectXPWidgetData.calculateXPForLevel(level + 1);
      final progress = (xp % 1000) / 1000.0; // Progress to next level

      // Determine trend
      String trend = 'stable';
      if (snapshot.improvingSubjects.contains(subject)) {
        trend = 'up';
      } else if (snapshot.decliningSubjects.contains(subject)) {
        trend = 'down';
      }

      final data = SubjectXPWidgetData(
        subject: subject,
        currentXP: xp,
        level: level,
        xpForNextLevel: xpForNext,
        progress: progress,
        mastery: mastery,
        trend: trend,
      );

      return SubjectXPWidget(
        data: data,
        onTap: () {
          // Track subject card tap
          _analytics.logEvent(
            eventName: 'dashboard_subject_card_tapped',
            parameters: {
              'subject': subject,
              'level': level,
              'xp': xp,
              'mastery': mastery,
            },
          );
          // Navigate to subject details
          AppRouter.pushNamed(context, '/subject/$subject');
        },
      );
    }).toList();
  }

  // === FRIEND ACTIVITY ===
  Widget _buildFriendActivity() {
    if (_dashboardData == null) return const SizedBox.shrink();

    final activities =
        _dashboardData!['friendActivity'] as List<Map<String, dynamic>>? ?? [];

    final activityData = activities.map((activity) {
      return FriendActivityWidgetData(
        friendId: activity['friendId'] ?? '',
        friendUsername: activity['friendUsername'] ?? 'Unknown',
        friendAvatarUrl: activity['friendAvatarUrl'] ?? '',
        activityType: activity['type'] ?? 'unknown',
        description: activity['description'] ?? '',
        timestamp: activity['timestamp'] as DateTime? ?? DateTime.now(),
        metadata: activity['metadata'] as Map<String, dynamic>? ?? {},
      );
    }).toList();

    return FriendActivityFeedWidget(
      activities: activityData,
      onViewAll: () {
        // Track friend activity view
        _analytics.logEvent(
          eventName: 'dashboard_friend_activity_view_all',
          parameters: {
            'activity_count': activities.length,
          },
        );
        AppRouter.pushNamed(context, '/social/friends');
      },
    );
  }

  // === HELPER: Get weak spot recommendation ===
  String _getWeakSpotRecommendation(WeakSpotAlert weakSpot) {
    if (weakSpot.urgency == 'critical') {
      return 'Review immediately! This topic needs urgent attention.';
    } else if (weakSpot.urgency == 'high') {
      return 'Schedule a review session soon to prevent further decay.';
    } else {
      return 'Consider reviewing this topic when you have time.';
    }
  }

  // === MARKETPLACE EARNINGS WIDGET ===
  Widget _buildMarketplaceEarnings() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadMarketplaceEarnings(),
      builder: (context, snapshot) {
        // Don't show widget if no data or no earnings
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!;
        final totalEarnings = data['totalEarnings'] as int? ?? 0;
        final publishedNotes = data['publishedNotes'] as int? ?? 0;
        final totalUnlocks = data['totalUnlocks'] as int? ?? 0;

        // Don't show widget if user hasn't published anything
        if (publishedNotes == 0) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.amber.shade700.withValues(alpha: 0.15),
                      Colors.orange.shade600.withValues(alpha: 0.10),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.monetization_on,
                            color: Colors.amber,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Marketplace Earnings',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'From your published content',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Stats Row
                    Row(
                      children: [
                        // Total Earnings
                        Expanded(
                          child: _buildEarningStat(
                            '💰 Total Earned',
                            '$totalEarnings LP',
                            Colors.amber,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Published Items
                        Expanded(
                          child: _buildEarningStat(
                            '📦 Published',
                            '$publishedNotes',
                            Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Total Unlocks
                        Expanded(
                          child: _buildEarningStat(
                            '🔓 Unlocks',
                            '$totalUnlocks',
                            Colors.green,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              _analytics.logEvent(
                                eventName:
                                    'dashboard_marketplace_view_earnings',
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const MyEarningsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.analytics, size: 18),
                            label: const Text('View Earnings'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              _analytics.logEvent(
                                eventName: 'dashboard_marketplace_publish',
                              );
                              _showPublishOptions(context);
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Publish'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.amber,
                              side: BorderSide(
                                  color: Colors.amber.withValues(alpha: 0.5)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Helper: Build earning stat card
  Widget _buildEarningStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Load marketplace earnings data
  Future<Map<String, dynamic>> _loadMarketplaceEarnings() async {
    try {
      final user = firebase_auth.FirebaseAuth.instance.currentUser;
      if (user == null) return {};

      final marketplaceService = MarketplaceService();
      final earnings = await marketplaceService.getCreatorEarnings(user.uid);

      // Track if earnings widget is shown
      if (earnings['publishedNotes'] != null &&
          earnings['publishedNotes'] > 0) {
        _analytics.logEvent(
          eventName: 'dashboard_marketplace_widget_shown',
          parameters: {
            'total_earnings': earnings['totalEarnings'],
            'published_notes': earnings['publishedNotes'],
          },
        );
      }

      return earnings;
    } catch (e) {
      Logger.error('Error loading marketplace earnings: $e');
      return {};
    }
  }

  /// Show publish options bottom sheet
  void _showPublishOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor.withValues(alpha: 0.95),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.95),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What do you want to publish?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.description, color: Colors.white),
              ),
              title: const Text(
                'Study Notes',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Upload PDF notes to marketplace',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PublishNoteScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.collections, color: Colors.white),
              ),
              title: const Text(
                'Flashcard Deck',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Coming soon - Publish custom decks',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              enabled: false,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}
